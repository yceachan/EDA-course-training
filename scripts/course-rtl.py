"""Recover the three remaining RTL examples from the local Word handout."""
from pathlib import Path
from zipfile import ZipFile
import re
import xml.etree.ElementTree as ET

source = Path("materials/In-Practice/EDA技术复习内容/timer等参考.docx")
with ZipFile(source) as file:
    tree = ET.fromstring(file.read("word/document.xml"))
text = "\n".join("".join(n.text or "" for n in p.findall(".//{*}t"))
                 for p in tree.findall(".//{*}p"))
text = re.sub(r"//.*", "", text).replace("Endmodule", "endmodule")
for num, top, first, marker, last in [
    (5,"SEQ_DETECTOR","`define DLY","`define WAVES_ALL","MONITOR"),
    (6,"FIFO","module FIFO","`define   WD","MONITOR"),
    (7,"APB_BUS","`define UD #1","`define   WD","FAKE_CPU"),
]:
    base = Path(f"build/lab{num:02}/ref")
    base.mkdir(parents=True,exist_ok=True)
    section = text[text.index(first):]
    rtl = section[:section.index("endmodule")+9]
    rtl = re.sub(r"module\s+"+top+r"\b","module "+top+"_GOLDEN",rtl)
    bench = section[section.index(marker):]
    bench = bench[:bench.index("endmodule",bench.index("module "+last))+9]
    if num == 5:
        bench=bench.replace("Sim.fsdb","course.vcd")
    if num == 6:
        bench=re.sub(r"output\s+FIFO_IN;", "output [7:0] FIFO_IN;",bench)
    if num == 7:
        # Word dropped spaces between keywords and identifiers, and the instance name.
        def spaces(src):
            return re.sub(r'\b(input|output|reg|wire|integer|task|parameter|`define)(?=[A-Za-z_])',
                          r'\1 ',src)
        rtl=spaces(rtl)
        bench=spaces(bench).replace("`definereset","`define reset").replace("FAKE_CPUI_FAKE_CPU","FAKE_CPU I_FAKE_CPU")
    (base/"gold.v").write_text("`timescale 1ns/100ps\n"+rtl+"\n")
    (base/"course.v").write_text("`timescale 1ns/100ps\n"+bench+"\n")
    if num == 5:
        bench=bench.replace("course.vcd","sampled.vcd").replace(
            "always @(OUT_VALID, G_OUT_VALID, DATA_OUT, G_DATA_OUT)",
            "always @(posedge SYSCLK) if(RST_B)").replace("OUT_VALID !=", "OUT_VALID !==").replace("DATA_OUT !=", "DATA_OUT !==")
        bench=bench.replace("integer error;", "integer error, checks=0;").replace(
            "if (OUT_VALID !==", "checks=checks+1;\nif (^{OUT_VALID,DATA_OUT} === 1'bx || OUT_VALID !==")
        bench=bench.replace("if (MONITOR1.error == 0)", """$display("sampled checks=%0d errors=%0d", MONITOR1.checks, MONITOR1.error);
if (!MONITOR1.checks) $fatal(1,"no comparisons");
if (MONITOR1.error == 0)""")
    elif num == 6:
        bench=bench.replace("reg     error;", "reg error; integer checks=0;")
        bench=re.sub(r'always @\(posedge SYSCLK or posedge RST_B\)\s+if\(\(FULL',"""always @(posedge SYSCLK) if (RST_B) begin
      #2;
      checks=checks+1;
      if((^{FULL,EMPTY,FIFO_OUT}===1'bx) || (FULL""",bench)
        bench=bench.rstrip().removesuffix("endmodule")+"end\nendmodule"
        bench=bench.replace("if(sim.I_MONITOR_0.error == 1)", """$display("sampled checks=%0d errors=%0d", I_MONITOR_0.checks, I_MONITOR_0.error);
if (!I_MONITOR_0.checks) $fatal(1,"no comparisons");
if(sim.I_MONITOR_0.error == 1)""")
    elif num == 7:
        # The handout's clock is 20 ns. Restore the specified 25 MHz clock,
        # drive the missing reference wires and replace unconditional success.
        bench=bench.replace("PRDATA(PRDATA_GOLDEN)","PRDATA(PRDATA)")
        bench=bench.replace("parameter SYSCLK_CYCLE= 20","parameter SYSCLK_CYCLE= 40")
        bench=bench.replace("APB_BUS I_APB", """APB_BUS_GOLDEN ref_timer(.PRDATA(PRDATA_GOLDEN),.INT_B(INT_B_GOLDEN),.*);
MONITOR monitor(.*);
APB_BUS I_APB""")
        bench=re.sub(r'\$display\s*\("[@ ]+Test  Pass.*?;', 'monitor.summary;',bench)
    if num != 5:
        bench=bench.replace("module  sim;","module sim;").replace("module sim;",'module sim;\ninitial begin $dumpfile("sampled.vcd"); $dumpvars(0,sim); end')
    (base/"sampled.v").write_text(bench+"\n")
