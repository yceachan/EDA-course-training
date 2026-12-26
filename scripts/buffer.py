"""Buffer a flattened Yosys netlist for ICsprout55 9T SVT (or LVT/Nangate), then repair min paths."""
from collections import defaultdict
import json
import math
import os
from pathlib import Path
import re
import sys

top = os.environ['DESIGN']
core_lib = os.environ.get('CORE_LIB', '')
vt = Path(core_lib).stem.split('_')[0].upper()
is_ics55 = 'ics55' in core_lib.lower() or 'svt' in Path(core_lib).name.lower() or vt in ('LVT', 'HVT')
is_sky = 'sky130' in core_lib.lower()

stage = sys.argv[1]
design = json.loads(Path(sys.argv[2]).read_text())
module = design['modules'][top]
cells = module['cells']
signals = [b for c in cells.values() for bits in c['connections'].values()
           for b in bits if isinstance(b, int)]
next_bit = max(signals) + 1
added = 0


def buffer(src, size=2):
    global added, next_bit
    dst = next_bit
    next_bit += 1
    added += 1
    if is_ics55:
        ctype, out_pin = f'BUFX{size}_9T{vt}', 'Y'
    elif is_sky:
        ctype, out_pin = f'sky130_fd_sc_hd__buf_{size}', 'X'
    else:
        ctype, out_pin = f'BUF_X{size}', 'Z'
    cells[f'{stage}_buf_{added}'] = {
        'type': ctype,
        'parameters': {}, 'attributes': {}, 'hide_name': 0,
        'port_directions': {'A': 'input', out_pin: 'output'},
        'connections': {'A': [src], out_pin: [dst]}}
    return dst


def distribute(src, sinks):
    # Keep the driving cell's load bounded as well as the leaf fanout.
    if len(sinks) > 8:
        step = max(8, math.ceil(len(sinks) / 8))
        for i in range(0, len(sinks), step):
            distribute(buffer(src, 4 if len(sinks) > 32 else 2), sinks[i:i+step])
    else:
        for pin in sinks:
            pin[0] = src


if stage == 'tree':
    sinks = defaultdict(list)
    for c in cells.values():
        for name, pin in c['connections'].items():
            if name in ('CK', 'CLK'):  # Keep the ideal clock network intact.
                continue
            if c['port_directions'][name] == 'input' and len(pin) == 1 and isinstance(pin[0], int):
                sinks[pin[0]].append(pin)
    inputs = {b: name for name, port in module['ports'].items()
              if port['direction'] == 'input' for b in port['bits']}
    # MAC16 uses ABC for combinational fanout. Distribute reset and register Q loads here.
    if top == 'mac16':
        reg_outputs = {c['connections']['Q'][0] for c in cells.values()
                       if c['type'].startswith('DFF')}
    for bit, pins in sinks.items():
        name = inputs.get(bit)
        if name in ('clk', 'CLK'):
            continue
        if top == 'mac16' and name != 'rst_n' and bit not in reg_outputs:
            continue
        src = bit
        if name and len(pins) > 1:
            src = buffer(src, 4 if len(pins) > 16 else 2)
        distribute(src, pins)
else:
    report = Path(sys.argv[3]).read_text().split('max_delay/setup')[0]
    # Use only endpoint rows of the min-delay table, not transition violations.
    violations = re.findall(r'^(\w+)/(D|RN|SN) \(DFF\w+\)\s+\S+\s+\S+\s+(-[\d.]+) \(VIOLATED\)', report, re.M)
    for cell, pin, slack in violations:
        path = cells[cell]['connections'][pin]
        # Approximate light-load buffer delay, followed by a fresh max/min analysis.
        for _ in range(math.ceil((-float(slack) + .01) / .025)):
            path[0] = buffer(path[0], 1)
    outputs = re.findall(r'^(\w+)\[(\d+)\] \(output\).*? (-[\d.]+) \(VIOLATED\)', report, re.M)
    for name, index, slack in outputs:
        bits = module['ports'][name]['bits']
        for _ in range(math.ceil((-float(slack) + .01) / .025)):
            bits[int(index)] = buffer(bits[int(index)], 1)
        module['netnames'][name]['bits'] = bits
    print('min-delay endpoints targeted:', len(violations) + len(outputs))
print(stage, 'buffers inserted:', added)
Path(stage+'.json').write_text(json.dumps(design))
