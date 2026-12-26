"""Prepare local simulation sources from question 1 of the course handout."""
from pathlib import Path
import re
from xml.etree import ElementTree
from zipfile import ZipFile

root = Path(__file__).resolve().parents[2]
source = root / "materials/In-Practice/EDA技术复习内容/timer等参考.docx"
with ZipFile(source) as doc:
    tree = ElementTree.fromstring(doc.read("word/document.xml"))
paragraphs = ["".join(t.text or "" for t in p.findall(".//{*}t"))
              for p in tree.findall(".//{*}p")]
text = "\n".join(paragraphs)
first = text[text.index("`define UD"):text.index("3、Timer参考逻辑综合脚本")]
# Leave the auxiliary testcase out of the root set: sim already drives both cases.
rtl, bench = first.split("2、testbench", 1)
rtl, count = re.subn(r"\bmodule\s+TIMER\b", "module TIMER_GOLDEN", rtl)
if count != 1:
    raise ValueError("Expected one TIMER definition in question 1")
bench = bench[bench.index("`define reset"):]
out = root / "build/lab04/ref"
out.mkdir(parents=True, exist_ok=True)
# The design fragment uses a unit delay. Match the bench's explicit timescale.
(out / "TIMER_GOLDEN.v").write_text("`timescale 1s/1ms\n" + rtl)
(out / "raw.v").write_text(bench)

# Retain the exact monitor for replay. In the second run sample after #1 updates.
event = "always @(posedge SYSCLK or posedge RST_B)"
if bench.count(event) != 1:
    raise ValueError("Review MONITOR sampling in this handout revision")
aligned = bench.replace(event, event + " #1.5")
(out / "aligned.v").write_text(aligned)
