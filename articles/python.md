# Reading a study folder from Python

A study folder that biocohort writes is plain text: a YAML study file, a
CSV manifest, and one CSV file per log. Python reads all of it without
R. This article builds a small helper module with pandas and PyYAML,
checks the study file against the JSON Schema that ships with the
package, rebuilds the tumor and normal pairs with the same ids that
[`sample_pairs()`](https://www.samuelbharti.com/biocohort/reference/sample_pairs.md)
gives in R, and hands the samples to a Snakemake workflow.

The code was run with pandas 3.1.2, PyYAML 6.0.5, jsonschema 4.26.0, and
Snakemake 9.27.2. The output below comes from those runs.

## The study folder

The folder comes from a small exome study: three patients, a tumor and a
normal exome for P1 and P2, and a tumor only for P3. In R, the normal
sample of P2 was flagged for low coverage, and the cohort was written
out. The sarek results sit on a shared drive whose location differs
between machines, so the path to them is written under the `STUDY_DATA`
variable:

``` r

cohort <- cohort_qc(
  cohort, "P2_N",
  scope = "sample", action = "flag",
  reason = "mean coverage 18x, under the 30x cutoff"
)
write_study_yaml(
  cohort, "exome-study/study.yaml",
  relative = TRUE, env = "STUDY_DATA"
)
```

That call wrote three files:

``` text
exome-study/
  study.yaml
  manifest.csv
  qc_log.csv
```

The study file reads:

``` yaml
manifest: manifest.csv
study:
  study_id: EXOME
  title: Tumor and normal exomes
sample_cols: batch
paths:
  sarek: ${STUDY_DATA}/sarek
logs:
  qc: qc_log.csv
```

The manifest has one row per sample. The flag set by
[`cohort_qc()`](https://www.samuelbharti.com/biocohort/reference/cohort_qc.md)
is in the `qc_status` and `qc_reason` columns:

``` text
subject_id,species,sex,assay,sample_id,role,lane,fastq_1,fastq_2,batch,qc_status,qc_reason
P1,human,F,wes,P1_T,tumor,L001,fastq/P1_T_R1.fastq.gz,fastq/P1_T_R2.fastq.gz,b1,,
P1,human,F,wes,P1_N,normal,L001,fastq/P1_N_R1.fastq.gz,fastq/P1_N_R2.fastq.gz,b1,,
P2,human,M,wes,P2_T,tumor,L002,fastq/P2_T_R1.fastq.gz,fastq/P2_T_R2.fastq.gz,b2,,
P2,human,M,wes,P2_N,normal,L002,fastq/P2_N_R1.fastq.gz,fastq/P2_N_R2.fastq.gz,b2,flagged,"mean coverage 18x, under the 30x cutoff"
P3,human,M,wes,P3_T,tumor,L001,fastq/P3_T_R1.fastq.gz,fastq/P3_T_R2.fastq.gz,b2,,
```

## A helper module

Save this as `studyfolder.py`. Each function does one step. Where
biocohort has a rule for that step in R, the function follows it.

``` python
"""Read a study folder written by biocohort."""

import json
import os
import re
from pathlib import Path

import pandas as pd
import yaml
from jsonschema import Draft202012Validator

# Columns that stay with the sample, as in biocohort's validate_manifest().
SAMPLE_KEYS = ["subject_id", "assay", "sample_id", "role"]
KNOWN_SAMPLE_COLS = (
    "specimen_id library_id vendor_id replicate lane run flowcell strandedness "
    "fastq_1 fastq_2 bam cram vcf matrix_dir h5 qc_status qc_reason"
).split()
ENV_TOKEN = re.compile(r"\$\{([A-Za-z_][A-Za-z0-9_]*)\}")


def load_study(path):
    """The study file as a dict."""
    with open(path, encoding="utf-8") as f:
        return yaml.safe_load(f)


def check_study(doc, schema_path):
    """One message per place where the study file breaks the schema."""
    schema = json.loads(Path(schema_path).read_text(encoding="utf-8"))
    errors = Draft202012Validator(schema).iter_errors(doc)
    return [
        f"{'/'.join(map(str, e.absolute_path)) or '(top level)'}: {e.message}"
        for e in sorted(errors, key=lambda e: list(map(str, e.absolute_path)))
    ]


def expand_env(p):
    """Fill each ${NAME} in a path from the environment."""

    def value(match):
        name = match.group(1)
        if not os.environ.get(name):
            raise ValueError(f"{name} is not set. The study file uses it in {p}")
        return os.environ[name]

    return ENV_TOKEN.sub(value, p)


def study_path(p, base_dir):
    """A path from the study file, relative to its folder unless absolute."""
    p = Path(expand_env(p))
    return p if p.is_absolute() else Path(base_dir) / p


def read_manifest(doc, base_dir):
    """Every manifest file of the study, stacked, with each value as text."""
    entries = doc["manifest"]
    if not isinstance(entries, list):
        entries = [entries]
    tables = []
    for entry in entries:
        if isinstance(entry, str):
            entry = {"path": entry}
        tbl = pd.read_csv(
            study_path(entry["path"], base_dir),
            dtype=str,
            keep_default_na=False,
            na_values=["", "NA"],
        )
        if "assay" in entry and "assay" not in tbl.columns:
            tbl["assay"] = entry["assay"]
        tables.append(tbl)
    manifest = pd.concat(tables, ignore_index=True)
    if "role" not in manifest.columns:
        manifest["role"] = pd.NA
    if "species" not in manifest.columns and "species" in doc:
        manifest["species"] = doc["species"]
    if "species" in manifest.columns:
        manifest["species"] = manifest["species"].str.strip().str.lower()
    return manifest


def split_manifest(manifest, sample_cols=()):
    """The subject table and the sample table of a manifest."""
    if isinstance(sample_cols, str):
        sample_cols = [sample_cols]
    sample_level = set(SAMPLE_KEYS) | set(KNOWN_SAMPLE_COLS) | set(sample_cols)
    other = [c for c in manifest.columns if c in sample_level and c not in SAMPLE_KEYS]
    sample_tbl = manifest[SAMPLE_KEYS + other]
    subject_cols = [c for c in manifest.columns if c not in sample_level]
    by_subject = manifest[["subject_id", *subject_cols]].groupby(
        "subject_id", sort=False
    )
    varies = by_subject.nunique() > 1
    bad = [
        f"{s} ({c})" for s in varies.index for c in varies.columns if varies.at[s, c]
    ]
    if bad:
        raise ValueError(f"Subject-level columns that vary: {', '.join(bad)}")
    subject_tbl = by_subject.first().reset_index()
    return subject_tbl, sample_tbl


def sample_pairs(samples, role_a="tumor", role_b="normal", sep="__"):
    """Each role_a sample paired with each role_b sample of its subject and assay."""
    keys = ["subject_id", "assay", "sample_id"]
    side_a = samples.loc[samples["role"] == role_a, keys]
    side_b = samples.loc[samples["role"] == role_b, keys]
    pairs = side_a.merge(side_b, on=["subject_id", "assay"], suffixes=("_a", "_b"))
    pairs["pair_id"] = pairs["sample_id_a"] + sep + pairs["sample_id_b"]
    return pairs
```

A few of these rules are easy to get wrong in pandas:

- `dtype=str` with `keep_default_na=False` keeps every id as written.
  Without it, pandas reads a subject id such as `007` as the number 7.
  Only an empty cell or the text `NA` is missing, which is the rule of
  [`read_manifest()`](https://www.samuelbharti.com/biocohort/reference/read_manifest.md).
- A column is sample-level when it is one of the four sample columns,
  one of the names in `KNOWN_SAMPLE_COLS`, or listed under `sample_cols`
  in the study file. Every other column describes the subject.
- A subject-level column can be empty in some rows of a subject. The
  subject table takes the value that is given. Two different values for
  one subject are an error, as they are in R.
- The `manifest` key holds one path, a list of paths, or a list of
  entries with a `path` and an `assay`. The `assay` of an entry fills
  the `assay` column only when that file has none.

## Reading the manifest

Paths in the study file are relative to the folder of the study file, so
the folder can sit anywhere:

``` python
from pathlib import Path

from studyfolder import load_study, read_manifest, split_manifest

study = Path("exome-study/study.yaml")
doc = load_study(study)
manifest = read_manifest(doc, study.parent)
subjects, samples = split_manifest(manifest, doc.get("sample_cols", []))
print(subjects)
print(samples[["subject_id", "sample_id", "role", "batch", "qc_status"]])
```

``` text
  subject_id species sex
0         P1   human   F
1         P2   human   M
2         P3   human   M
  subject_id sample_id    role batch qc_status
0         P1      P1_T   tumor    b1       NaN
1         P1      P1_N  normal    b1       NaN
2         P2      P2_T   tumor    b2       NaN
3         P2      P2_N  normal    b2   flagged
4         P3      P3_T   tumor    b2       NaN
```

The two tables hold the same rows and values as `cohort@subject_tbl` and
`cohort@sample_map` in R.

## Paths and environment variables

`study_path()` reads a local path the way
[`read_study_yaml()`](https://www.samuelbharti.com/biocohort/reference/read_study_yaml.md)
does. It does not handle a URI such as `s3://bucket/x`, which R keeps as
written. The QC log path is relative and resolves against the study
folder. The `sarek` path names `STUDY_DATA`, and an unset variable is an
error:

``` python
from studyfolder import study_path

print(study_path(doc["logs"]["qc"], study.parent).as_posix())
print(study_path(doc["paths"]["sarek"], study.parent).as_posix())
```

``` text
exome-study/qc_log.csv
Traceback (most recent call last):
  ...
ValueError: STUDY_DATA is not set. The study file uses it in ${STUDY_DATA}/sarek
```

With the variable set, the path points to the shared drive:

``` python
import os

os.environ["STUDY_DATA"] = "/mnt/shared/exome"
print(study_path(doc["paths"]["sarek"], study.parent).as_posix())
```

``` text
/mnt/shared/exome/sarek
```

An empty variable is an error too. Without that check,
`${STUDY_DATA}/sarek` would turn into `/sarek`. R applies the same rule,
so one study file works in both languages on every machine that sets the
variable.

## Checking the study file

The schema is in the installed package. Copy it into the study folder
once, from R:

``` r

file.copy(
  system.file("schema", "study.schema.json", package = "biocohort"),
  "exome-study"
)
```

`check_study()` returns an empty list for a valid file:

``` python
from studyfolder import check_study

print(check_study(doc, "exome-study/study.schema.json"))
```

``` text
[]
```

A study file edited by hand can carry mistakes that R would only report
when it reads the file. The schema finds them in Python first. This one
has four:

``` python
import yaml

broken = yaml.safe_load("""
manifest: manifest.csv
sample_col: [batch]
unique_by: [assay]
analyses:
  - name: mutect2
    level: pairs
""")
for message in check_study(broken, "exome-study/study.schema.json"):
    print(message)
```

``` text
(top level): Additional properties are not allowed ('sample_col' was unexpected)
analyses/0: 'assay' is a required property
analyses/0/level: 'pairs' is not one of ['subject', 'sample', 'pair', 'contrast', 'cohort']
unique_by: ['assay'] is not valid under any of the given schemas
```

The last message is terse. `unique_by` is either `sample_id` or a list
that holds `sample_id`, such as `[assay, sample_id]`.

## Tumor and normal pairs

[`sample_pairs()`](https://www.samuelbharti.com/biocohort/reference/sample_pairs.md)
in R pairs every tumor sample with every normal sample of the same
subject and assay, and names the pair `<tumor><sep><normal>`, with `__`
as the default `sep`. The helper does the same join:

``` python
from studyfolder import sample_pairs

print(sample_pairs(samples))
print(sample_pairs(samples, sep="_vs_")["pair_id"].tolist())
```

``` text
  subject_id assay sample_id_a sample_id_b     pair_id
0         P1   wes        P1_T        P1_N  P1_T__P1_N
1         P2   wes        P2_T        P2_N  P2_T__P2_N
['P1_T_vs_P1_N', 'P2_T_vs_P2_N']
```

In R, `sample_pairs(cohort@sample_map, sep = "_vs_")` gives the same two
ids. P3 has no normal sample, so it has no pair.

## Samples that failed QC

[`cohort_qc()`](https://www.samuelbharti.com/biocohort/reference/cohort_qc.md)
with `action = "flag"` keeps the sample and sets `qc_status` to
`flagged`. With `action = "drop"` the sample leaves the cohort, so it is
not in the manifest at all. Either way, the QC log keeps the decision
and its reason. The log is written with an empty cell as the only
missing value, so it is read with `na_values=[""]`:

``` python
import pandas as pd

from studyfolder import study_path

qc = pd.read_csv(
    study_path(doc["logs"]["qc"], study.parent),
    dtype=str,
    keep_default_na=False,
    na_values=[""],
)
print(qc[["scope", "id", "action", "reason"]])

if "qc_status" in samples.columns:
    samples = samples[samples["qc_status"].isna()]
print(samples["sample_id"].tolist())
print(sample_pairs(samples)["pair_id"].tolist())
```

``` text
    scope    id action                                   reason
0  sample  P2_N   flag  mean coverage 18x, under the 30x cutoff
['P1_T', 'P1_N', 'P2_T', 'P3_T']
['P1_T__P1_N']
```

With P2_N set aside, P2 has no pair left.

## A Snakemake workflow

The same helper gives a Snakefile its samples and pairs. Put the
Snakefile and `studyfolder.py` in the study folder and run Snakemake
there:

``` python
from studyfolder import load_study, read_manifest, sample_pairs, split_manifest

doc = load_study("study.yaml")
manifest = read_manifest(doc, ".")
subjects, samples = split_manifest(manifest, doc.get("sample_cols", []))
if "qc_status" in samples.columns:
    samples = samples[samples["qc_status"].isna()]
SAMPLES = samples.set_index("sample_id")
PAIRS = sample_pairs(samples, sep="_vs_").set_index("pair_id")


rule all:
    input:
        expand("trimmed/{sample}_R1.fastq.gz", sample=SAMPLES.index),
        expand("calls/{pair}.vcf.gz", pair=PAIRS.index),


rule fastp:
    input:
        r1=lambda w: SAMPLES.loc[w.sample, "fastq_1"],
        r2=lambda w: SAMPLES.loc[w.sample, "fastq_2"],
    output:
        r1="trimmed/{sample}_R1.fastq.gz",
        r2="trimmed/{sample}_R2.fastq.gz",
    shell:
        "fastp -i {input.r1} -I {input.r2} -o {output.r1} -O {output.r2}"


rule mutect2:
    input:
        tumor=lambda w: f"bam/{PAIRS.loc[w.pair, 'sample_id_a']}.bam",
        normal=lambda w: f"bam/{PAIRS.loc[w.pair, 'sample_id_b']}.bam",
    output:
        "calls/{pair}.vcf.gz",
    params:
        normal=lambda w: PAIRS.loc[w.pair, "sample_id_b"],
    shell:
        "gatk Mutect2 -R ref.fa -I {input.tumor} -I {input.normal} "
        "-normal {params.normal} -O {output}"
```

`fastp` runs once per sample and `mutect2` once per pair. The FASTQ
paths come from the manifest, relative to the study folder. The rule
that aligns the reads into `bam/{sample}.bam` is not shown. `-normal`
takes the sample name of the normal BAM’s read group, so that rule sets
the read group sample to the sample id.

A dry run, with empty files standing in for the FASTQ files and the two
BAM files of P1, lists the jobs:

``` text
$ snakemake -n -c1
...
Job stats:
job        count
-------  -------
fastp          4
mutect2        1
all            1
total          6
```

Four samples passed QC, so `fastp` runs four times. P1 is the only
subject with a tumor and a normal that both passed, so `mutect2` runs
once, for `P1_T_vs_P1_N`.

## Further reading

- [Tumor and normal exomes with
  nf-core/sarek](https://www.samuelbharti.com/biocohort/articles/tumor-normal-sarek.md)
  builds a study like this one in R and reads the pipeline results back.
- The manifest format is described in `manifest.md`, next to the schema:
  `system.file("schema", "manifest.md", package = "biocohort")`.
