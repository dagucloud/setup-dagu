# setup-dagu

A GitHub Action that installs a [Dagu](https://github.com/dagucloud/dagu) release on the runner and adds `dagu` to `PATH`.

## Usage

```yaml
steps:
  - uses: actions/checkout@v7
  - uses: dagucloud/setup-dagu@v1
    with:
      version: v2.27.0
  - run: dagu start etl.yaml
```

Pin `version` for repeatable runs. `latest` installs the newest release at the time the job runs.

## Inputs

| Name | Default | Description |
| --- | --- | --- |
| `version` | `latest` | Release to install, such as `v2.27.0` or `2.27.0`, or `latest`. |

## Outputs

| Name | Description |
| --- | --- |
| `version` | The installed version, such as `2.27.0`. |
| `path` | The directory that holds the `dagu` binary. |

## Report Runs to Dagu Console

A run in a workflow can report to [Dagu Console](https://console.dagu.sh) with a run key, without running a Dagu server or taking a license. Console keeps the run's history, alerts when it fails, and links each run to its GitHub Actions run.

1. In Console, open **Servers** and create a run key under **Jobs**.
2. Add it to the repository as a secret named `DAGU_CLOUD_RUN_KEY`.
3. Set it on the step that runs the DAG:

```yaml
on:
  schedule:
    - cron: "0 3 * * *"

jobs:
  etl:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
      - uses: dagucloud/setup-dagu@v1
        with:
          version: v2.28.0
      - run: dagu start etl.yaml
        env:
          DAGU_CLOUD_RUN_KEY: ${{ secrets.DAGU_CLOUD_RUN_KEY }}
```

Job runs need Dagu v2.28 or later. See [Job Runs](https://docs.dagu.sh/overview/console-job-runs).

## Runners

- **Linux**: x64, ARM64, x86, and ARM.
- **macOS**: x64 and ARM64.
- **Windows**: x64, ARM64, and x86.

The action checks the download against the release's `checksums.txt`. A self-hosted runner keeps the binary in its tool cache, so each version is downloaded once per runner.
