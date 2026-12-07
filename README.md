# slurm-top

`slurm-top` is a terminal dashboard and snapshot tool for viewing Slurm cluster
allocations. It combines node capacity from `scontrol` with queued and running
job allocations from `squeue`, then presents cluster and per-user CPU, GPU, and
memory totals.

> Allocation is not utilization. The reported figures are Slurm resource
> allocations; they are not sampled CPU use, GPU use, or process RSS.

## Requirements

- Go 1.23 or later (to build from source)
- A Slurm environment with `scontrol` and `squeue` on `PATH`
- Permission to query the Slurm controller

## Build and test

```sh
make build             # builds ./slurm-top
make test
make vet
make fmt
```

Or build directly with `go build -o slurm-top .`. Remove the local binary with
`make clean`.

## Install from source

```sh
sudo make install                    # installs /usr/local/bin/slurm-top
make install PREFIX=$HOME/.local     # per-user install, no root needed
make install DESTDIR=/tmp/stage      # stage under a scratch root
```

`make install` builds the binary and installs it to `$(PREFIX)/bin`, and
installs the manual page to `$(PREFIX)/share/man/man1`. `PREFIX` defaults to
`/usr/local`, and `BINDIR`, `MANDIR` and `DESTDIR` are also honored. This is
for unpackaged local installs; use the release packages below for
distribution-managed installs. For a `PREFIX` outside the default `man` search
path (such as `$HOME/.local`), set `MANPATH` to include `$PREFIX/share/man`.

## Install release packages

GitHub releases include Linux `amd64` packages:

```sh
# Rocky Linux / RHEL-family systems
sudo dnf install ./slurm-top_*.x86_64.rpm

# Ubuntu / Debian-family systems
sudo apt install ./slurm-top_*_amd64.deb
```

The package installs `slurm-top` to `/usr/bin/slurm-top`, which is the
appropriate path for distribution-managed executables. Use `/usr/local/bin`
for a manual, administrator-local installation that is not managed by a
package. Slurm client commands (`squeue` and `scontrol`) and controller-query
permission are still required at runtime.

Packages also install the manual page. After installation, run:

```sh
man slurm-top
```

## Usage

```sh
# Opens the live terminal UI when stdout is a terminal.
./slurm-top

# Print a one-time, pipe-friendly snapshot.
./slurm-top | less

# Select the initial user sort (gpu is the default).
./slurm-top --sort mem

# Emit one JSON snapshot; with --watch, output is newline-delimited JSON.
./slurm-top --format json
./slurm-top --format json --watch 5s > snapshots.ndjson

# Refresh noninteractive output every five seconds.
./slurm-top --format top --watch 5s

# Use the node-oriented views.
./slurm-top --format grid
./slurm-top --format detail --all
```

Run `./slurm-top --help` for all flags. Key options are:

| Option | Description |
| --- | --- |
| `--format top|json|grid|detail|table` | Select the output format (`top` is the default). |
| `--sort gpu|cpu|mem|jobs|user` | Initial sort for the per-user view. |
| `--watch 5s` | Refresh interval; zero (the default) prints once outside the interactive UI. |
| `--timeout 10s` | Timeout for each Slurm query. |
| `--interactive` | Require/use an alternate-screen terminal UI. |
| `--all` | Include non-GPU nodes in node-oriented views. |
| `--prometheus-url URL` | Prometheus server URL for hardware utilization telemetry. |
| `--prometheus-user USER` | Prometheus HTTP basic auth username. |
| `--prometheus-password PASS` | Prometheus HTTP basic auth password. |
| `--no-prometheus` | Disable Prometheus hardware utilization queries. |

`--format dashboard` remains accepted as a compatibility alias for `grid`.

## Interactive controls

The default `top` UI refreshes every five seconds when attached to a terminal.
The summary defaults to running GPU allocation descending; opening a user
shows that user's jobs sorted by elapsed time descending. Use **Up/Down** or
the mouse wheel to select a user, **Right** or **Enter** to open their job
list, and **Left** or **Escape** to return. Returning restores the prior
summary sort and selection. The menu shows `USER`, `ACCOUNT`, `QOS`, `NODES`, and `EFFICIENCY`; the active
lower-pane view is highlighted. The selected user's job table uses the
`USER` menu label, an account's job table uses the `ACCOUNT` menu label, and a QoS details view uses the `QOS` menu label. Use **Tab** and **Shift-Tab** to cycle through `USER`, `ACCOUNT`, `QOS`,
`NODES`, and `EFFICIENCY`. The selected user's or account's jobs, or a QoS's details, are opened with **Right** or
**Enter**. You can also click the `USER`, `ACCOUNT`, `QOS`, `NODES`, or `EFFICIENCY` menu item to select it. A
horizontal rule separates the menu from the
current view. In `QOS`, a table displays Quality of Service allocations and pending demand across sortable columns. Selecting a QoS row and pressing **Right** or **Enter** opens that QoS's scrollable details view displaying job states, running allocations, pending requests, runtime/elapsed metrics, limits, users, accounts, partitions, nodes, and jobs; press **Escape** or **Left** to return to the QOS table. In `NODES`, directional arrows select nodes in the displayed grid;
clicking a node or pressing **Enter** replaces the grid with that node's
scrollable details. The details begin with the node, state, and available boot
time, followed by `ALLOCATED` and `UTILIZED` boxes containing GPU, `GPU MEM`,
CPU, and memory bars. Utilization denominators match the allocations above.
When Prometheus hardware telemetry is enabled, the `UTILIZED` box reports
observed active GPU counts and compute duty cycles from NVIDIA DCGM, total GPU
framebuffer VRAM usage, OS active CPU core count, and used host memory. Each
running job on the node follows in a box labeled with its ID, user, and account,
showing observed compute utilization across its allocated GPUs, allocated GPU
VRAM consumption, cgroup active CPU core usage, and cgroup host memory usage.
A job spanning several nodes is shown with only the CPUs, memory, and GPUs Slurm
placed on the displayed node, against that node's usage; the `EFFICIENCY` score
instead covers the job's whole allocation and usage across every node.
Node-detail telemetry is a recent snapshot, not a job-lifetime figure: each
value is the mean of the 5 most recent readings taken 30 s apart (the last
2.5 minutes). If a refresh fails, the last reading for that node is kept.
If Prometheus is unavailable or disabled with `--no-prometheus`, unmeasured
numerators display `?` placeholders. Jobs with 0 GPUs allocated render 0% empty
bars and 0/0 / 0/0G without `?` placeholders. All columns (GPU, GPU MEM, CPU,
MEM) align vertically with uniform status bar lengths across groups. Typed H200
and H200-MIG GPU allocations are shown separately; generic GPU allocations remain
generically labeled. Press **Escape** to return to the grid; the mouse wheel
scrolls the details. In `EFFICIENCY`, a table ranks all currently running jobs
across the cluster by resource efficiency score. The program automatically begins
calculating telemetry in the background on startup and recalculates it serially
at most once a minute, so lifetime queries do not starve node-detail lookups. The
table is maintained in a hot in-memory cache, displaying the last cached version
until the new calculation is ready so pane navigation remains instantaneous. The
score weights GPU compute
duty cycle, GPU VRAM usage, CPU core usage, and host memory usage equally across
requested resource types, normalized against Slurm requested/allocated resources.
Each resource utilization is the median over the job's lifetime, computed by
Prometheus (`quantile_over_time`) from the job's start time. Before taking the
median, the job's samples are combined at each instant: job-level cgroup series
(excluding per-step and per-task series) are summed across all of the job's
nodes, and DCGM series are summed across exactly the GPUs Slurm assigned on each
node. GPU VRAM usage is measured against the framebuffer of those GPUs. If any
Prometheus query fails or exceeds the 30-second calculation budget, the previous
cached table is kept rather than showing zero scores. When a job does not request
GPUs (0 GPUs allocated), GPU compute and GPU memory are weighted as 0 so they do
not count towards the efficiency score calculation (which evaluates requested CPU
and host memory equally). The table defaults to sorting by least efficient first
(ascending score), with shortcuts `s` or `e` to sort by score. Columns include
`JOB ID`, `USER`, `ACCOUNT`, `SCORE`, `ELAPSED`, `GPU`, `CPU`, `C:G`, `MEM`,
`M:C`, `QOS`, `PARTITION`, and `NAME`.

Press **Up** from the first row to focus the column header; use **Left/Right**
to choose a column and **Enter** to sort it descending, then ascending on the
next Enter (or ascending first for `SCORE`). Click a column heading to sort (click again to reverse it), or
click a summary row to open that user's jobs. In a job table that is wider than the terminal, use
**Left/Right** while a row is focused to scroll horizontally; **Left** at its
left edge returns to the summary. Keyboard sorting shortcuts are `s`/`e` (efficiency score), `g` (GPU),
`c` (CPU), `m` (memory), `j` (running jobs), `u` (user), and `a` (account); `r` refreshes;
`q` or Ctrl-C exits.

Summary columns show running and pending `GPU`, `CPU`, `C:G` (CPU per GPU),
`MEM`, and `M:C` (decimal GB per CPU). Job columns include account, QoS,
progress, elapsed/requested time, partition, resources, and job name. Columns
size themselves to visible content and reserve sort-arrow space.

Mouse support requires an SGR-mouse-compatible terminal. The program restores
the screen and mouse mode on exit. Set `NO_COLOR=1` or `CLICOLOR=0` to disable
color in supported node displays.

## Data and metric semantics

- Running-job totals come from `squeue --json` `tres_alloc_str`.
- Pending demand comes from `tres_req_str` and is shown separately from live
  allocations.
- Capacity comes from `scontrol show node -o`.
- Selected GPU-node details show `BootTime` as the node-reported operating
  system boot time when Slurm provides it. Their `UTILIZED` box uses the
  allocated resources as denominators and `RealMemory - FreeMem` as approximate
  node memory use when both values are comparable; CPU and GPU utilization are
  shown as unknown when unavailable.
- The interactive header uses separate CPU, memory, and GPU boxes. Allocation
  bars use capacity on allocatable nodes only; the non-bold line beneath each
  bar reports unschedulable capacity as a share of all scheduler capacity. GPU
  shows H200 and H200-MIG allocations separately; generic or other GPU types
  remain part of aggregate GPU totals but not those typed bars.
- Job QoS, partition, start/end time, and requested time limit come from
  `squeue --json`. Elapsed time is rendered as
  `percent% [elapsed|requested]`; unknown or unlimited requested time displays
  `-`.
- Memory values in tables are rounded decimal GB (displayed as G); aggregate memory summaries
  use decimal TB (displayed as T).
- A failed refresh retains the prior interactive snapshot and reports the
  error.

Slurm capacity, reserved capacity, and allocated resources may not agree
exactly. `FreeMem` is node-wide and cannot be attributed to a user; this tool
deliberately does not infer per-user observed usage. A telemetry or accounting
backend with per-job access would be required for measured utilization.

## Project layout

- `main.go` — CLI parsing, node collection, and node-oriented rendering
- `top.go`, `top_run.go`, `top_interactive.go` — per-user snapshot collection
  and terminal UI
- `grid.go`, `dashboard.go`, `interactive.go` — node-oriented display helpers
- `*_test.go` — parser, rendering, and UI behavior tests
- `Makefile` — standard build, test, vet, format, and clean targets

## Publishing a release

GitHub Actions packages a published GitHub release using
[GoReleaser](https://goreleaser.com/). To publish, push the intended version
commit, create an annotated tag such as `v1.0.0`, push the tag, then use
GitHub's **Releases → Draft a new release** flow and publish that tag. The
workflow runs tests and vet, builds the Linux `amd64` binary, creates `.deb`
and `.rpm` packages (including the manual page), and uploads them to the
release.

See [AGENTS.md](AGENTS.md) for contribution guidance.
