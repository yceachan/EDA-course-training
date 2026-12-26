"""Buffer a flattened Yosys netlist, then repair negative min paths at their sinks."""
from collections import defaultdict
import json
import math
import os
from pathlib import Path
import re
import sys

top = os.environ['DESIGN']
sky = top == 'i2c_chip'
stage = sys.argv[1]
design = json.loads(Path(sys.argv[2]).read_text())
module = design['modules'][top]
cells = module['cells']
signals = [b for c in cells.values() for bits in c['connections'].values()
           for b in bits if isinstance(b, int)]
next_bit = max(signals) + 1
added = 0


def buffer(src, size=1):
    global added, next_bit
    dst = next_bit
    next_bit += 1
    added += 1
    output = 'X' if sky else 'Z'
    cells[f'{stage}_buf_{added}'] = {
        'type': f'sky130_fd_sc_hd__buf_{size}' if sky else f'BUF_X{size}',
        'parameters': {}, 'attributes': {}, 'hide_name': 0,
        'port_directions': {'A': 'input', output: 'output'},
        'connections': {'A': [src], output: [dst]}}
    return dst


def distribute(src, sinks):
    # Keep the driving cell's load bounded as well as the leaf fanout.
    if len(sinks) > 8:
        step = max(8, math.ceil(len(sinks) / 8))
        for i in range(0, len(sinks), step):
            distribute(buffer(src, 2), sinks[i:i+step])
    else:
        for pin in sinks:
            pin[0] = src


if stage == 'tree':
    sinks = defaultdict(list)
    for c in cells.values():
        for name, pin in c['connections'].items():
            if name == 'CLK' and sky:  # Keep the ideal clock network intact.
                continue
            if c['port_directions'][name] == 'input' and len(pin) == 1 and isinstance(pin[0], int):
                sinks[pin[0]].append(pin)
    inputs = {b: name for name, port in module['ports'].items()
              if port['direction'] == 'input' for b in port['bits']}
    for bit, pins in sinks.items():
        name = inputs.get(bit)
        if name in ('clk', 'CLK'):
            continue
        src = bit
        if name:
            # Delay reset release once, upstream of the reset distribution tree.
            for _ in range(7 if name == 'RST_B' else 1):
                src = buffer(src)
        distribute(src, pins)
else:
    report = Path(sys.argv[3]).read_text()
    # Use only endpoint rows of the min-delay table, not transition violations.
    violations = re.findall(r'^(\w+)/(D|RN|SN) \(DFF\w+\)\s+\S+\s+\S+\s+(-[\d.]+) \(VIOLATED\)', report, re.M)
    for cell, pin, slack in violations:
        path = cells[cell]['connections'][pin]
        # Approximate light-load delay, followed by a fresh max/min analysis.
        for _ in range(math.ceil((-float(slack) + .01) / .019)):
            path[0] = buffer(path[0])
    print('min-delay endpoints repaired:', len(violations))
print(stage, 'buffers inserted:', added)
Path(stage+'.json').write_text(json.dumps(design))
