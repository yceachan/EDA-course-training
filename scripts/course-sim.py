"""Unpack only the paired front-end course designs. Leave the archives unchanged."""
import io
from pathlib import Path
import re
from zipfile import ZipFile

with ZipFile(next(Path('materials/In-Practice/lab').glob('VCS*.zip'))) as outer:
    for lab,archive in [('lab08','i2c.zip'),('lab09','TWO_STAGE_CPU_TB.zip')]:
        dest=Path('build')/lab/'course'
        inner=next(x for x in outer.namelist() if x.endswith('/'+archive))
        with ZipFile(io.BytesIO(outer.read(inner))) as z:
            for x in z.namelist():
                if x.endswith('/') or '..' in Path(x).parts:
                    continue
                path=Path(*Path(x).parts[1:])
                if lab=='lab08' and path.parts[0] not in ['src','tb','sim','syn']:
                    continue
                if lab=='lab09' and path.suffix not in ['.vh','.v'] and path.name!='Makefile':
                    continue
                data=z.read(x)
                out=dest/path
                out.parent.mkdir(parents=True,exist_ok=True)
                if path.suffix in ('.v','.tc'):
                    if lab=='lab08':
                        if x.endswith(".v"):
                            data=b"`timescale 1ns/1ps\n"+data
                        # Icarus lacks unpacked task array ports. Keep byte indices.
                        data=re.sub(rb'\[7:0\]\s+(data|DataIn|DataOut)\[2\]',rb'[1:0][7:0] \1',data)
                        # I2C idles high before the first START, including in 2-state simulation.
                        data=re.sub(rb"reg\s+(scl|sda);",rb"reg \1 = 1'b1;",data) if x.endswith('i2c_tb.v') else data
                        data=re.sub(rb'\bchecker\b',b'check_word',data)
                        data=re.sub(rb'\$fsdbDumpfile.*?\$fsdbDumpMDA.*?;',b'$dumpfile("../wave.vcd"); $dumpvars(0,i2c_tb);',data,flags=re.S)
                    else:
                        data=re.sub(rb'(`define tc_\w+) +\(',rb'\1(',data)
                if x.endswith('/i2c_tb.v'):
                    data=data.replace(b"$dumpvars(0,i2c_tb);", b"`ifdef GATE\n $dumpvars(1,i2c_tb);\n`else\n $dumpvars(0,i2c_tb);\n`endif")
                    data=data.replace(b'`ifdef rw_test', b'`ifdef DIRECTED\n`include "directed.tc"\n`endif\n`ifdef rw_test', 1)
                    # Trace injected conditions separately from the built-in checks.
                    data=re.sub(rb'(`include "../tb/testcase/(fsm_err_\d_test).tc")',
                                rb'\1\n $display("\2 after release state=%b next=%b", i2c_slave_inst.i2c_protocol_inst.state, i2c_slave_inst.i2c_protocol_inst.next_state);',data)
                    # The chip shares one open-drain wire. Release the master before each ACK.
                    chip=re.sub(rb'i2c_slave i2c_slave_inst\(.*?\);', b"""
   tri1 SDA;
   assign SDA = sda ? 1'bz : 1'b0;
   assign sda_out = SDA;
   i2c_chip chip(.clk(clk), .rst_n(rst_n), .scl(scl), .SDA(SDA));""", data, count=1, flags=re.S)
                    chip=re.sub(rb'(end\s+scl = 0;)(\s+#100;\s+scl = 1;\s+#100;\s+if\(!sda_out)',rb"\1 sda = 1;\2",chip)
                    chip=chip.replace(b'$display("%t :NACK receive",$time);',b'$fatal(1,"missing ACK");')
                    (out.parent/'chip_tb.v').write_bytes(chip)
                if x.endswith('/SIM.v'):
                    # Flattened netlist has fixed widths, no parameter overrides.
                    gate=re.sub(rb'\bTWO_STAGE_CPU\s*#\(.*?\) DUT',b'TWO_STAGE_CPU DUT',data,flags=re.S)
                    (dest/'SIM_gate.v').write_bytes(gate)
                out.write_bytes(data)
