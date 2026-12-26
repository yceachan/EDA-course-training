# EDA-course-training unified CLI (single lab mapping lives in scripts/lab.py).
# Works both from repo root (`just run mac`, `just sta iic ss`) and from inside
# `codebase/labXX/` without passing a lab argument (`just run`, `just sim`, `just sta ss`).

set shell := ["bash", "-euo", "pipefail", "-c"]

py := "python3 scripts/lab.py --cwd '" + invocation_directory() + "'"

# Optional local-only recipes (e.g. private course report rendering, Git-ignored)
import? 'course-report/local.just'

# Show available CLI commands grouped by category
[private]
default:
    @just --list --unsorted

# ---------------------------------------------------------------------------
# setup: environment & PDK
# ---------------------------------------------------------------------------

# Check Fedora EDA toolchains, OpenSTA, ICsprout55 PDK and materials readiness
[group('setup')]
doctor:
    @{{py}} doctor

# Fetch & build OpenSTA master + SHA-256 verified ICsprout55 55 nm PDK
[group('setup')]
setup:
    bash scripts/fetch-sta.sh
    bash scripts/fetch-ics55.sh

# List all 10 labs with their id, aliases (timer/fifo/apb/iic/cpu/mac...), top and clock
[group('setup')]
labs:
    @{{py}} labs

# ---------------------------------------------------------------------------
# run: full lab workflows (auto-infers lab when run inside codebase/labXX)
# ---------------------------------------------------------------------------

# Run full workflow for a lab (by number or name, e.g. `just run mac` / `just run timer`)
[group('run')]
run lab="":
    @{{py}} run {{lab}}

# Run all labs in a group: fpga (01-03), rtl (04-07), asic (08-09), core (10), open (04-10)
[group('run')]
run-group group:
    @{{py}} run-group {{group}}

# Run MAC16 (lab10) with selectable ICsprout55 Vt corner: lvt (default) | svt | hvt
[group('run')]
mac16 vt="lvt":
    @{{py}} mac16 {{vt}}

# ---------------------------------------------------------------------------
# verify: fast simulation, lint & coverage
# ---------------------------------------------------------------------------

# Run fast RTL simulation (omitting <lab> uses current codebase/labXX)
[group('verify')]
sim lab="":
    @{{py}} sim {{lab}}

# Run Verilator lint (-Wall); omits <lab> to lint current lab or all standalone RTL from root
[group('verify')]
lint lab="":
    @{{py}} lint {{lab}}

# Run synthesis / closure flow for a lab (omitting <lab> uses current codebase/labXX)
[group('verify')]
synth lab="":
    @{{py}} synth {{lab}}

# Run Verilator code coverage for lab08 (iic) or lab09 (cpu)
[group('verify')]
cov lab="":
    @{{py}} cov {{lab}}

# ---------------------------------------------------------------------------
# report: timing, power & dashboard
# ---------------------------------------------------------------------------

# Inspect STA / timing budget reports (`just sta mac ss`, or `just sta ss` inside codebase/lab10)
[group('report')]
sta arg1="" arg2="":
    @{{py}} sta {{arg1}} {{arg2}}

# Display lab10 (MAC16) TT 1 GHz gate-level VCD power breakdown
[group('report')]
power:
    @{{py}} power

# Display unified 10-lab dashboard from existing build/ artifacts
[group('report')]
summary:
    @{{py}} summary

# ---------------------------------------------------------------------------
# view: waveforms & schematics
# ---------------------------------------------------------------------------

# Open VCD waveform in GTKWave (`just wave iic gate`, or `just wave gate` inside codebase/lab08)
[group('view')]
wave arg1="" arg2="":
    @{{py}} wave {{arg1}} {{arg2}}

# Open generated RTL schematic SVG for a lab
[group('view')]
schematic lab="":
    @{{py}} schematic {{lab}}

# ---------------------------------------------------------------------------
# repo: docs & cleanup
# ---------------------------------------------------------------------------

# Verify all relative Markdown links in README.md and docs/
[group('repo')]
check-docs:
    @{{py}} check-docs

# Clean build/labXX (preserves build/ics55 and build/sta-power caches)
[group('repo')]
clean lab="":
    @{{py}} clean {{lab}}

# Remove build/ics55 and build/sta-power caches (requires `just setup` afterwards)
[group('repo')]
clean-cache:
    rm -rf build/ics55 build/sta-power
    @echo "Removed build/ics55 and build/sta-power"
