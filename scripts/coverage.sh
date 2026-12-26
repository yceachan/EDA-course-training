#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../build/$1/course"
if [[ $1 == lab08 ]]; then
    cd sim
    args=(--top-module i2c_tb -Dreset_test -Drw_test -Dmismatch_test -f file_list)
    model=Vi2c_tb
else
    args=(--top-module SIM TWO_STAGE_CPU.v G_TWO_STAGE_CPU.v FAKE_CPU.v MONITOR.v SIM.v)
    model=VSIM
fi
exec > >(tee coverage.log) 2>&1
set -x
verilator --binary -j 2 --timing --coverage-line --coverage-expr --coverage-toggle -Wno-fatal "${args[@]}" >cov-build.log 2>&1
obj_dir/"$model" >cov-sim.log
verilator_coverage --write-info coverage.info coverage.dat
verilator_coverage --annotate annotated --annotate-min 1 coverage.dat
if [[ $1 == lab08 ]]; then
    grep -Eq 'right result: +109$' cov-sim.log
    grep -Eq 'error result: +0$' cov-sim.log
else
    grep -q 'Test Pass' cov-sim.log
    test "$(grep -c ' OK ' cov-sim.log)" = 24
fi
python3 - <<'PY' | tee dut-coverage.txt
from pathlib import Path
from collections import defaultdict
counts = defaultdict(list)
for line in Path('coverage.dat').read_text().splitlines():
    if not line.startswith("C "):
        continue
    key, hits = line.rsplit("' ",1)
    info = dict(field.split('\x02',1) for field in key.split('\x01')[1:])
    if info['f'].startswith('../src/') or info['f']=='TWO_STAGE_CPU.v':
        counts[info['t']].append((int(hits),info['f'],info['l'],info.get('o')))
for kind, records in sorted(counts.items()):
    missing = [r for r in records if not r[0]]
    print(kind,len(records)-len(missing),'/',len(records))
    for rec in missing[:3]:
        print('  miss',*rec[1:])
PY
