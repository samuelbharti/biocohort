# Checking a study folder from Node.js

A study folder that biocohort wrote is plain text: a YAML study file, a
CSV manifest, and CSV logs. Other tools can read it without R. This
article builds a small Node.js module that checks the study file against
the schema that ships with biocohort, reads the manifest into subjects
and samples, counts the samples of each assay, pairs tumor and normal
samples, and looks for the result files of each pair. The last section
runs the same check on every pull request.

## The study folder

The folder is like the one that [Tumor and normal exomes with
nf-core/sarek](https://www.samuelbharti.com/biocohort/articles/tumor-normal-sarek.md)
writes, with an RNA-seq sample added for two of the patients:

``` text
study/
  study.yaml
  manifest.csv
  qc_log.csv
```

[`write_study_yaml()`](https://www.samuelbharti.com/biocohort/reference/write_study_yaml.md)
wrote `study.yaml`. The sarek results sit on a shared drive whose
location differs from one machine to the next, so the call named
`env = "STUDY_DATA"`, and the `sarek` entry of `paths` starts with
`${STUDY_DATA}`:

``` yaml
manifest: manifest.csv
study:
  study_id: EXOME1
  title: Tumor and normal exomes
paths:
  sarek: ${STUDY_DATA}/sarek
analyses:
- name: contamination
  assay: wes
  level: pair
  format: tsv
  path_template: '{root}/variant_calling/mutect2/{pair_id}/{pair_id}.mutect2.contamination.table'
  root_key: sarek
  reader: readr::read_tsv
  key_cols:
  - subject_id
  - pair_id
  role_a: tumor
  role_b: normal
  pair_sep: _vs_
logs:
  qc: qc_log.csv
```

The schema is copied into the folder once, from an R session at the root
of the repository:

``` r

file.copy(
  system.file("schema", "study.schema.json", package = "biocohort"),
  "study/study.schema.json"
)
```

## Setup

The module needs three packages from npm:

``` sh
npm install yaml ajv csv-parse
```

The code below was run with Node.js 24, yaml 2, Ajv 8, and csv-parse 7.
Every function goes in one file, `scripts/study.mjs`. The `.mjs`
extension makes it an ES module, so it uses `import`:

``` js
import { readFileSync } from "node:fs";
import path from "node:path";
import { parse as parseYaml } from "yaml";
import Ajv2020 from "ajv/dist/2020.js";
import { parse as parseCsv } from "csv-parse/sync";
```

The `.js` at the end of `ajv/dist/2020.js` is needed. Ajv does not map
that path for ES modules, and without the extension Node stops with
`ERR_MODULE_NOT_FOUND`.

## Validating the study file

The schema follows JSON Schema draft 2020-12, so it needs the `Ajv2020`
class. The default `Ajv` class refuses to compile it, with
`no schema with key or ref "https://json-schema.org/draft/2020-12/schema"`.

``` js
export function readStudy(file) {
  return {
    dir: path.dirname(path.resolve(file)),
    doc: parseYaml(readFileSync(file, "utf8")),
  };
}

export function schemaErrors(doc, schemaFile) {
  const schema = JSON.parse(readFileSync(schemaFile, "utf8"));
  const ajv = new Ajv2020({ allErrors: true });
  const validate = ajv.compile(schema);
  if (validate(doc)) return [];
  return validate.errors.map((e) => {
    const where = e.instancePath || "/";
    const extra = e.params.additionalProperty ?? e.params.allowedValues;
    return extra ? `${where} ${e.message}: ${extra}` : `${where} ${e.message}`;
  });
}
```

`allErrors: true` reports every problem in the file, where the default
stops at the first one.

The schema marks `tumor_role` and `normal_role`, the old names of
`role_a` and `role_b`, with the `deprecated` keyword. `Ajv2020` knows
that keyword as an annotation, so strict mode accepts the schema with no
extra option, and a file that still uses an old name passes.

Here is a copy of `study.yaml` with two mistakes: a level that does not
exist and a misspelled key.

``` yaml
- name: contamination
  assay: wes
  level: patient
  ...
  pair_seperator: _vs_
```

`schemaErrors()` names both, with the place in the file where each one
is:

``` js
const { doc } = readStudy("study/bad.yaml");
console.log(schemaErrors(doc, "study/study.schema.json").join("\n"));
```

``` text
/analyses/0 must NOT have additional properties: pair_seperator
/analyses/0/level must be equal to one of the allowed values: subject,sample,pair,contrast,cohort
```

## Paths

A path in the study file is relative to the folder of the study file
unless it is absolute. A `${NAME}` in a path is filled from the
environment. An unset or empty variable is an error, the same as in
[`read_study_yaml()`](https://www.samuelbharti.com/biocohort/reference/read_study_yaml.md),
because an empty `STUDY_DATA` would turn `${STUDY_DATA}/sarek` into
`/sarek`.

``` js
export function expandEnv(p) {
  return p.replace(/\$\{([A-Za-z_][A-Za-z0-9_]*)\}/g, (token, name) => {
    const value = process.env[name];
    if (!value) {
      throw new Error(`The study file uses ${name}, which is not set. Path: ${p}`);
    }
    return value;
  });
}

export function studyPath(p, dir) {
  const expanded = expandEnv(p);
  return path.isAbsolute(expanded) ? expanded : path.resolve(dir, expanded);
}
```

Without `STUDY_DATA`, a script that needs the sarek path stops with:

``` text
Error: The study file uses STUDY_DATA, which is not set. Path: ${STUDY_DATA}/sarek
```

## Reading the manifest

The manifest format is described in `manifest.md`, next to the schema in
`system.file("schema", package = "biocohort")`. The rules that matter
here:

- Every value is text. An id such as `007` stays `007`, so the reader
  keeps each value as a string. csv-parse does that unless it is asked
  to cast.
- An empty cell or the text `NA` is a missing value.
- `assay`, `sample_id`, `role`, a list of known columns such as
  `fastq_1`, and the columns named in `sample_cols` stay with the
  sample. Every other column describes the subject, and two different
  values for one subject are an error.
- `manifest` can be one path, a list of paths, or a list of entries with
  a `path` and an `assay`. The `assay` fills the assay column of a file
  that has none. The files are stacked by column name.
- `species` is stored in lower case. The `species` key of the study file
  fills it when the manifest has no such column.

``` js
const KEY_COLS = ["assay", "sample_id", "role"];
const KNOWN_SAMPLE_COLS = [
  "specimen_id", "library_id", "vendor_id", "replicate", "lane", "run",
  "flowcell", "strandedness", "fastq_1", "fastq_2", "bam", "cram", "vcf",
  "matrix_dir", "h5", "qc_status", "qc_reason",
];

function readTable(file) {
  const tsv = /\.(tsv|tab)$/i.test(file);
  const rows = parseCsv(readFileSync(file, "utf8"), {
    columns: true,
    delimiter: tsv ? "\t" : ",",
    bom: true,
    skip_empty_lines: true,
  });
  // Every value stays a string. An empty cell or NA is missing.
  return rows.map((row) =>
    Object.fromEntries(
      Object.entries(row).map(([k, v]) => [k, v === "" || v === "NA" ? null : v]),
    ),
  );
}

export function manifestFiles(doc, dir) {
  const entries = Array.isArray(doc.manifest) ? doc.manifest : [doc.manifest];
  return entries
    .map((e) => (typeof e === "string" ? { path: e } : e))
    .map((e) => ({ path: studyPath(e.path, dir), assay: e.assay ?? null }));
}

export function readManifest(doc, dir) {
  const rows = manifestFiles(doc, dir).flatMap(({ path: file, assay }) =>
    readTable(file).map((row) =>
      assay && !("assay" in row) ? { ...row, assay } : row,
    ),
  );
  for (const row of rows) {
    if (doc.species && !("species" in row)) row.species = doc.species;
    if (row.species) row.species = row.species.trim().toLowerCase();
  }
  return splitManifest(rows, [doc.sample_cols ?? []].flat());
}

export function splitManifest(rows, sampleCols = []) {
  const columns = [...new Set(rows.flatMap(Object.keys))];
  const sampleLevel = new Set([...KEY_COLS, ...KNOWN_SAMPLE_COLS, ...sampleCols]);
  const subjectCols = columns.filter((c) => !sampleLevel.has(c));
  const extraCols = columns.filter((c) => sampleLevel.has(c) && !KEY_COLS.includes(c));

  const subjects = new Map();
  const conflicts = [];
  for (const row of rows) {
    if (!row.subject_id || !row.assay || !row.sample_id) {
      throw new Error(`A row is missing subject_id, assay, or sample_id: ${JSON.stringify(row)}`);
    }
    if (!subjects.has(row.subject_id)) {
      subjects.set(row.subject_id, Object.fromEntries(subjectCols.map((c) => [c, null])));
    }
    const subject = subjects.get(row.subject_id);
    for (const col of subjectCols) {
      const value = row[col] ?? null;
      if (value === null) continue;
      if (subject[col] === null) subject[col] = value;
      else if (subject[col] !== value) conflicts.push(`${row.subject_id} (${col})`);
    }
  }
  if (conflicts.length > 0) {
    throw new Error(`Subject-level columns that vary: ${[...new Set(conflicts)].join(", ")}`);
  }

  const samples = rows.map((row) => ({
    subject_id: row.subject_id,
    assay: row.assay,
    sample_id: row.sample_id,
    role: row.role ?? null,
    ...Object.fromEntries(extraCols.map((c) => [c, row[c] ?? null])),
  }));
  return { subjects: [...subjects.values()], samples };
}
```

`bom: true` drops the byte order mark that Excel puts at the start of a
CSV file it saves. Without it, the first column name would not be
`subject_id`.

This reader keeps the split and the subject conflict check. It does not
repeat every check of
[`validate_manifest()`](https://www.samuelbharti.com/biocohort/reference/validate_manifest.md),
such as the one for two ids that differ only by letter case, and it
reads CSV and TSV files but not Excel files. On the folder above, and on
a folder with a TSV file and a list of manifest entries, it gives the
same subject table and sample map as
[`read_study_yaml()`](https://www.samuelbharti.com/biocohort/reference/read_study_yaml.md).

## Completeness and pairs

[`completeness()`](https://www.samuelbharti.com/biocohort/reference/completeness.md)
counts the samples of each subject in each assay, with a zero where a
subject has none. `samplePairs()` follows
[`sample_pairs()`](https://www.samuelbharti.com/biocohort/reference/sample_pairs.md):
in each subject and assay, it pairs every sample of `role_a` with every
sample of `role_b`, and the pair id is the two sample ids joined by
`sep`.

``` js
export function completeness({ subjects, samples }) {
  const assays = [...new Set(samples.map((s) => s.assay))].sort();
  return subjects
    .map((s) => s.subject_id)
    .sort()
    .map((id) => {
      const row = { subject_id: id };
      for (const assay of assays) {
        row[assay] = samples.filter((s) => s.subject_id === id && s.assay === assay).length;
      }
      return row;
    });
}

export function samplePairs(samples, { assay, roleA = "tumor", roleB = "normal", sep = "__" } = {}) {
  const inAssay = samples.filter((s) => assay === undefined || s.assay === assay);
  return inAssay
    .filter((a) => a.role === roleA)
    .flatMap((a) =>
      inAssay
        .filter((b) => b.role === roleB && b.subject_id === a.subject_id && b.assay === a.assay)
        .map((b) => ({
          subject_id: a.subject_id,
          assay: a.assay,
          sample_id_a: a.sample_id,
          sample_id_b: b.sample_id,
          pair_id: `${a.sample_id}${sep}${b.sample_id}`,
        })),
    );
}

export function renderPath(template, tokens) {
  return template.replace(/\{([^}]+)\}/g, (token, name) => {
    if (tokens[name] === undefined) throw new Error(`No value for ${token} in ${template}`);
    return tokens[name];
  });
}
```

`renderPath()` fills a `path_template` and stops on a token it has no
value for, as
[`load_analyses()`](https://www.samuelbharti.com/biocohort/reference/load_analyses.md)
does.

## A status script

`scripts/status.mjs` puts the pieces together. For each pair-level
analysis it builds the pairs with the roles and the separator of the
spec, fills the path template, and reports which files exist:

``` js
import { existsSync } from "node:fs";
import {
  readStudy, readManifest, completeness, samplePairs, renderPath, studyPath,
} from "./study.mjs";

const { doc, dir } = readStudy("study/study.yaml");
const cohort = readManifest(doc, dir);

console.table(cohort.subjects);
console.table(cohort.samples.map(({ subject_id, assay, sample_id, role, qc_status }) =>
  ({ subject_id, assay, sample_id, role, qc_status })));
console.table(completeness(cohort));

for (const spec of doc.analyses ?? []) {
  if (spec.level !== "pair") continue;
  const root = studyPath(doc.paths[spec.root_key], dir);
  const pairs = samplePairs(cohort.samples, {
    assay: spec.assay, roleA: spec.role_a, roleB: spec.role_b, sep: spec.pair_sep,
  });
  console.table(pairs);
  for (const pair of pairs) {
    const file = renderPath(spec.path_template, { root, ...pair });
    console.log(spec.name, pair.pair_id, existsSync(file) ? "found" : "missing");
  }
}
```

The contamination table of P1 is in place, and the run for P2 has not
finished:

``` text
┌─────────┬────────────┬─────────┬─────┐
│ (index) │ subject_id │ species │ sex │
├─────────┼────────────┼─────────┼─────┤
│ 0       │ 'P1'       │ 'human' │ 'F' │
│ 1       │ 'P2'       │ 'human' │ 'M' │
│ 2       │ 'P3'       │ 'human' │ 'M' │
└─────────┴────────────┴─────────┴─────┘
┌─────────┬────────────┬────────────┬───────────┬──────────┬───────────┐
│ (index) │ subject_id │ assay      │ sample_id │ role     │ qc_status │
├─────────┼────────────┼────────────┼───────────┼──────────┼───────────┤
│ 0       │ 'P1'       │ 'wes'      │ 'P1_T'    │ 'tumor'  │ null      │
│ 1       │ 'P1'       │ 'wes'      │ 'P1_N'    │ 'normal' │ null      │
│ 2       │ 'P2'       │ 'wes'      │ 'P2_T'    │ 'tumor'  │ 'flagged' │
│ 3       │ 'P2'       │ 'wes'      │ 'P2_N'    │ 'normal' │ null      │
│ 4       │ 'P3'       │ 'wes'      │ 'P3_T'    │ 'tumor'  │ null      │
│ 5       │ 'P1'       │ 'bulk_rna' │ 'P1_RNA'  │ null     │ null      │
│ 6       │ 'P2'       │ 'bulk_rna' │ 'P2_RNA'  │ null     │ null      │
└─────────┴────────────┴────────────┴───────────┴──────────┴───────────┘
┌─────────┬────────────┬──────────┬─────┐
│ (index) │ subject_id │ bulk_rna │ wes │
├─────────┼────────────┼──────────┼─────┤
│ 0       │ 'P1'       │ 1        │ 2   │
│ 1       │ 'P2'       │ 1        │ 2   │
│ 2       │ 'P3'       │ 0        │ 1   │
└─────────┴────────────┴──────────┴─────┘
┌─────────┬────────────┬───────┬─────────────┬─────────────┬────────────────┐
│ (index) │ subject_id │ assay │ sample_id_a │ sample_id_b │ pair_id        │
├─────────┼────────────┼───────┼─────────────┼─────────────┼────────────────┤
│ 0       │ 'P1'       │ 'wes' │ 'P1_T'      │ 'P1_N'      │ 'P1_T_vs_P1_N' │
│ 1       │ 'P2'       │ 'wes' │ 'P2_T'      │ 'P2_N'      │ 'P2_T_vs_P2_N' │
└─────────┴────────────┴───────┴─────────────┴─────────────┴────────────────┘
contamination P1_T_vs_P1_N found
contamination P2_T_vs_P2_N missing
```

P3 has a tumor sample only, so it has no pair and no expected file. The
QC flag on P2_T comes from the `qc_status` column that
[`write_study_yaml()`](https://www.samuelbharti.com/biocohort/reference/write_study_yaml.md)
wrote into the manifest.

## A check on every pull request

`scripts/check-study.mjs` checks the study file against the schema,
checks that the files kept in git exist, and reads the manifest. It
exits with status 1 when any of them fails, which fails the CI job:

``` js
import { existsSync } from "node:fs";
import path from "node:path";
import {
  readStudy, schemaErrors, manifestFiles, readManifest, studyPath,
} from "./study.mjs";

const [file = "study/study.yaml", schema = "study/study.schema.json"] =
  process.argv.slice(2);
const { doc, dir } = readStudy(file);
const problems = schemaErrors(doc, schema);

if (problems.length === 0) {
  // The files kept in git next to the study file. The entries of `paths`
  // point to data outside the repository, so they are not checked here.
  const kept = [doc.corrections, doc.dictionary, ...Object.values(doc.logs ?? {})]
    .filter(Boolean)
    .map((p) => studyPath(p, dir));
  for (const f of [...manifestFiles(doc, dir).map((m) => m.path), ...kept]) {
    if (!existsSync(f)) problems.push(`missing file: ${path.relative(dir, f)}`);
  }
}
if (problems.length === 0) {
  try {
    readManifest(doc, dir);
  } catch (e) {
    problems.push(e.message);
  }
}

if (problems.length > 0) {
  console.error(problems.join("\n"));
  process.exit(1);
}
console.log(`${file}: ok`);
```

The CI runner has no `STUDY_DATA`, and the script never needs it: the
manifest and the logs sit next to the study file. On the folder as it
is:

``` text
study/study.yaml: ok
```

With `qc_log.csv` deleted:

``` text
missing file: qc_log.csv
```

With the sex of P2_N changed to `F` in `manifest.csv`:

``` text
Subject-level columns that vary: P2 (sex)
```

A workflow file runs the script when the study or the scripts change:

``` yaml
name: study

on:
  pull_request:
    paths:
      - "study/**"
      - "scripts/**"

jobs:
  check:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
      - uses: actions/setup-node@v7
        with:
          node-version: 24
          cache: npm
      - run: npm ci
      - run: node scripts/check-study.mjs study/study.yaml study/study.schema.json
```

`npm ci` installs the versions recorded in `package-lock.json`, so
commit that file with `package.json`.

[A study folder in
git](https://www.samuelbharti.com/biocohort/articles/study-folder.md)
covers the R side of the same folder: the `.env` file for `STUDY_DATA`,
the logs in git, and a schema check in a commit hook.
