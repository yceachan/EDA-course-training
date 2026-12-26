#!/usr/bin/env python3
"""Single-source-of-truth CLI dispatcher for EDA-course-training (invoked by justfile).

Supports:
- Lab lookup by number, labXX id, or friendly alias (e.g. timer, fifo, apb, iic, cpu, mac).
- Automatic lab inference from invocation directory when running inside codebase/labXX or build/labXX.
- Unified commands: labs, doctor, run, run-group, sim, lint, synth, sta, cov, power, summary, wave, schematic, check-docs, clean.
"""

from __future__ import annotations

import argparse
import os
import re
import shutil
import subprocess
import sys
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BUILD = ROOT / "build"
MATERIALS = ROOT / "materials"
DEFAULT_VIVADO = Path.home() / ".local/share/amd-2026.1/settings64.sh"
CORNERS = ("tt", "ss", "ff", "all")
GROUPS = ("fpga", "rtl", "asic", "core", "open")


@dataclass(frozen=True)
class Lab:
    id: str
    aliases: tuple[str, ...]
    top: str
    group: str
    clock: str
    desc: str
    default_vcd: str = "wave"
    needs_vivado: bool = False
    needs_materials: bool = False
    has_standalone_rtl: bool = True


# Single source of truth for all 10 course labs and their name aliases.
LABS: tuple[Lab, ...] = (
    Lab("lab01", ("1", "01", "lab1", "lab01", "decoder", "dec", "decoder2_4"),
        top="decoder2_4", group="fpga", clock="comb", desc="2–4 译码器",
        needs_vivado=True),
    Lab("lab02", ("2", "02", "lab2", "lab02", "colorbar", "color_bar", "color-bar", "hdmi"),
        top="color_bar", group="fpga", clock="74.22 MHz", desc="领航者 720p HDMI 彩带",
        needs_vivado=True, needs_materials=True),
    Lab("lab03", ("3", "03", "lab3", "lab03", "adv7611", "adv", "video"),
        top="video_bd_wrapper", group="fpga", clock="50/100 MHz", desc="米联客 ADV7611 视频 I/O",
        default_vcd="ack", needs_vivado=True, needs_materials=True, has_standalone_rtl=False),
    Lab("lab04", ("4", "04", "lab4", "lab04", "timer"),
        top="TIMER", group="rtl", clock="50 MHz", desc="分秒定时器",
        needs_materials=True),
    Lab("lab05", ("5", "05", "lab5", "lab05", "seq", "sequence", "seq_detector"),
        top="SEQ_DETECTOR", group="rtl", clock="20 MHz", desc="连续四点序列检测",
        needs_materials=True),
    Lab("lab06", ("6", "06", "lab6", "lab06", "fifo"),
        top="FIFO", group="rtl", clock="20 MHz", desc="同步 FIFO",
        needs_materials=True),
    Lab("lab07", ("7", "07", "lab7", "lab07", "apb", "apb_bus"),
        top="APB_BUS", group="rtl", clock="25 MHz", desc="APB 定时中断",
        needs_materials=True),
    Lab("lab08", ("8", "08", "lab8", "lab08", "i2c", "iic", "i2c_chip", "i2c_slave"),
        top="i2c_chip", group="asic", clock="50 MHz", desc="I²C 含 IO 顶层从机",
        default_vcd="directed", needs_materials=True),
    Lab("lab09", ("9", "09", "lab9", "lab09", "cpu", "two_stage_cpu"),
        top="TWO_STAGE_CPU", group="asic", clock="100 MHz", desc="两级流水 CPU",
        needs_materials=True, has_standalone_rtl=False),
    Lab("lab10", ("10", "lab10", "mac", "mac16"),
        top="mac16", group="core", clock="1 GHz", desc="55 nm 1 GHz 串行 MAC16"),
)

ALIAS_MAP: dict[str, Lab] = {
    alias.lower(): lab
    for lab in LABS
    for alias in lab.aliases
}


def die(msg: str, code: int = 2) -> None:
    print(f"error: {msg}", file=sys.stderr)
    sys.exit(code)


def lookup_lab(token: str) -> Lab | None:
    return ALIAS_MAP.get(token.strip().lower())


def infer_lab_from_cwd(cwd_str: str) -> Lab | None:
    try:
        rel = Path(cwd_str).resolve().relative_to(ROOT)
    except ValueError:
        return None
    for part in rel.parts:
        m = re.fullmatch(r"lab0?(\d{1,2})", part, re.IGNORECASE)
        if m:
            key = f"lab{int(m.group(1)):02d}"
            return lookup_lab(key)
    return None


def resolve_lab(token: str | None, cwd_str: str, required: bool = True) -> Lab | None:
    if token:
        lab = lookup_lab(token)
        if lab is not None:
            return lab
        names = ", ".join(f"{l.id}({l.aliases[-1]})" for l in LABS)
        die(f"unknown lab '{token}'. Valid labs/aliases include: {names} (run `just labs` for full list)")
    inferred = infer_lab_from_cwd(cwd_str)
    if inferred is not None:
        return inferred
    if required:
        die("no lab specified and current directory is not inside codebase/labXX (pass a lab id/name, e.g. `just run mac`, or run `just labs`)")
    return None


def resolve_lab_and_extra(arg1: str | None, arg2: str | None, cwd_str: str, extra_values: tuple[str, ...] | None = None):
    """Support both `just cmd <lab> [extra]` from root and `just cmd [extra]` from inside codebase/labXX."""
    if arg1 and arg2:
        return resolve_lab(arg1, cwd_str), arg2
    if arg1 and not arg2:
        lab = lookup_lab(arg1)
        if lab is not None:
            return lab, None
        inferred = infer_lab_from_cwd(cwd_str)
        if inferred is not None and (extra_values is None or arg1.lower() in extra_values):
            return inferred, arg1
        return resolve_lab(arg1, cwd_str), None
    return resolve_lab(None, cwd_str), None


def run_cmd(cmd: list[str] | str, *, cwd: Path = ROOT, shell: bool = False, env: dict[str, str] | None = None) -> int:
    merged_env = os.environ.copy()
    if env:
        merged_env.update(env)
    if isinstance(cmd, str):
        print(f"+ {cmd}", flush=True)
    else:
        print(f"+ {' '.join(cmd)}", flush=True)
    res = subprocess.run(cmd, cwd=str(cwd), shell=shell, env=merged_env)
    return res.returncode


def check_returncode(rc: int) -> None:
    if rc != 0:
        sys.exit(rc)


def vivado_prefix() -> str:
    if shutil.which("vivado"):
        return ""
    settings = Path(os.environ.get("VIVADO_SETTINGS", str(DEFAULT_VIVADO)))
    if settings.is_file():
        return f"source '{settings}' >/dev/null && "
    die(f"Vivado not found in PATH and VIVADO_SETTINGS ({settings}) does not exist")
    return ""


def require_materials(lab: Lab) -> None:
    if not (MATERIALS / "In-Practice").exists():
        die(f"{lab.id} ({lab.desc}) requires local course files under materials/ (not present in this clone)")


# ---------------------------------------------------------------------------
# Commands
# ---------------------------------------------------------------------------

def cmd_labs(_args) -> None:
    print(f"{'ID':<6} {'GROUP':<6} {'TOP':<18} {'CLOCK':<11} {'ALIASES':<32} DESCRIPTION")
    print("-" * 102)
    for l in LABS:
        pretty_aliases = ", ".join(a for a in l.aliases if not a.startswith("lab") and not a.isdigit())
        print(f"{l.id:<6} {l.group:<6} {l.top:<18} {l.clock:<11} {pretty_aliases:<32} {l.desc}")


def cmd_doctor(_args) -> None:
    def check_bin(name: str, ver_args: list[str], optional: bool = False):
        path = shutil.which(name)
        if not path:
            tag = "OPT " if optional else "MISS"
            print(f"  [{tag}] {name:<12} not found in PATH")
            return False
        try:
            out = subprocess.check_output([path, *ver_args], stderr=subprocess.STDOUT, text=True, timeout=5)
            first = next((ln.strip() for ln in out.splitlines() if ln.strip()), "ok")
        except Exception:
            first = path
        print(f"  [ OK ] {name:<12} {first[:72]}")
        return True

    print("=== Toolchain ===")
    ok = True
    ok &= check_bin("just", ["--version"])
    ok &= check_bin("iverilog", ["-V"])
    ok &= check_bin("verilator", ["--version"])
    ok &= check_bin("yosys", ["-V"])
    check_bin("gtkwave", ["--version"], optional=True)
    check_bin("dot", ["-V"], optional=True)

    viv = shutil.which("vivado")
    viv_cfg = Path(os.environ.get("VIVADO_SETTINGS", str(DEFAULT_VIVADO)))
    if viv:
        print(f"  [ OK ] {'vivado':<12} {viv}")
    elif viv_cfg.is_file():
        print(f"  [ OK ] {'vivado':<12} available via {viv_cfg}")
    else:
        print(f"  [OPT ] {'vivado':<12} not found (only needed for lab01..03 FPGA flows)")

    print("\n=== OpenSTA & ICsprout55 55 nm PDK ===")
    sta_bin = Path(os.environ.get("STA", str(BUILD / "sta-power/sta")))
    if sta_bin.is_file() and os.access(sta_bin, os.X_OK):
        ver = subprocess.check_output([str(sta_bin), "-version"], text=True).strip()
        print(f"  [ OK ] {'OpenSTA':<12} {ver} ({sta_bin.relative_to(ROOT) if sta_bin.is_relative_to(ROOT) else sta_bin})")
    else:
        print("  [MISS] OpenSTA      run `just setup` (scripts/fetch-sta.sh)")
        ok = False

    ics_files = ["svt_tt.lib", "svt_ss.lib", "svt_ff.lib", "lvt_tt.lib", "lvt_ss.lib", "lvt_ff.lib", "io_tt.lib", "io_ss.lib", "io_ff.lib", "gpio.v"]
    missing_ics = [f for f in ics_files if not (BUILD / "ics55" / f).is_file()]
    if not missing_ics:
        print(f"  [ OK ] {'ICsprout55':<12} 9T SVT/LVT/HVT + 3.3V GPIO ready (build/ics55/)")
    else:
        print(f"  [MISS] {'ICsprout55':<12} missing {', '.join(missing_ics[:4])}... run `just setup`")
        ok = False

    print("\n=== Course Materials (local, Git-ignored) ===")
    if (MATERIALS / "In-Practice").exists():
        print("  [ OK ] materials/   present (all 10 labs including course references enabled)")
    else:
        print("  [OPT ] materials/   absent (lab01, lab02 pixel core, lab10 MAC16 work standalone)")

    sys.exit(0 if ok else 1)


def cmd_sim(args) -> None:
    lab = resolve_lab(args.target, args.cwd)
    assert lab is not None
    if lab.id in ("lab01", "lab02", "lab10"):
        check_returncode(run_cmd(["bash", "scripts/sim.sh", lab.id]))
    elif lab.id == "lab03":
        require_materials(lab)
        check_returncode(run_cmd(["bash", "scripts/video-sim.sh", "lab03"]))
    elif lab.id in ("lab04", "lab05", "lab06", "lab07"):
        out_dir = BUILD / lab.id
        out_dir.mkdir(parents=True, exist_ok=True)
        rtl = f"codebase/{lab.id}/rtl/{lab.top}.v"
        tb = f"codebase/{lab.id}/tb/tb.sv"
        check_returncode(run_cmd(["iverilog", "-g2012", "-Wall", "-s", "tb", "-o", str(out_dir / "spec_fast"), rtl, tb]))
        check_returncode(run_cmd(["vvp", "./spec_fast"], cwd=out_dir))
    elif lab.id == "lab08":
        require_materials(lab)
        if not (BUILD / "lab08/course/sim/file_list").is_file():
            check_returncode(run_cmd(["python3", "scripts/course-sim.py"]))
        defs = ["-Dreset_test", "-Drw_test", "-Drst_err_test", "-Dmismatch_test", "-Dreg_addr_err_test",
                "-Dfsm_err_1_test", "-Dfsm_err_2_test", "-Dfsm_err_3_test", "-Dfsm_err_4_test", "-Dfsm_err_5_test"]
        sim_dir = BUILD / "lab08/course/sim"
        check_returncode(run_cmd(["iverilog", "-g2012", "-s", "i2c_tb", *defs, "-o", "sim", "-f", "file_list"], cwd=sim_dir))
        check_returncode(run_cmd(["vvp", "./sim"], cwd=sim_dir))
    elif lab.id == "lab09":
        require_materials(lab)
        if not (BUILD / "lab09/course/SIM.v").is_file():
            check_returncode(run_cmd(["python3", "scripts/course-sim.py"]))
        sim_dir = BUILD / "lab09/course"
        check_returncode(run_cmd(["iverilog", "-g2012", "-s", "SIM", "-o", "sim",
                                  "TWO_STAGE_CPU.v", "G_TWO_STAGE_CPU.v", "FAKE_CPU.v", "MONITOR.v", "SIM.v"], cwd=sim_dir))
        check_returncode(run_cmd(["vvp", "./sim"], cwd=sim_dir))


def lint_one(lab: Lab) -> int:
    rtl_dir = ROOT / "codebase" / lab.id / "rtl"
    files = sorted(rtl_dir.glob("*.v"))
    if not files:
        print(f"[SKIP] {lab.id} ({lab.desc}): no standalone RTL under codebase/{lab.id}/rtl/")
        return 0
    if lab.id == "lab08":
        # i2c_chip instantiates ICsprout55 PADs + course i2c_slave; lint when course sources & gpio.v exist
        gpio = BUILD / "ics55/gpio.v"
        course_src = sorted((BUILD / "lab08/course/src").glob("*.v"))
        if not gpio.is_file() or not course_src:
            print(f"[SKIP] lab08: requires build/ics55/gpio.v and build/lab08/course/src/*.v")
            return 0
        cmd = ["verilator", "--lint-only", "-Wno-DECLFILENAME", "-Wno-MULTITOP", "-Dfunctional",
               "--top-module", "i2c_chip", str(gpio), *(str(f) for f in course_src), *(str(f) for f in files)]
        return run_cmd(cmd)
    cmd = ["verilator", "--lint-only", "-Wall", "--top-module", lab.top, *(str(f) for f in files)]
    return run_cmd(cmd)


def cmd_lint(args) -> None:
    lab = resolve_lab(args.target, args.cwd, required=False)
    if lab is not None:
        check_returncode(lint_one(lab))
        return
    # At repo root with no target: lint all labs with standalone RTL
    rc = 0
    for l in LABS:
        if l.has_standalone_rtl and l.id != "lab08":
            rc |= lint_one(l)
    check_returncode(rc)


def cmd_synth(args) -> None:
    lab = resolve_lab(args.target, args.cwd)
    assert lab is not None
    if lab.id == "lab01":
        (BUILD / "lab01").mkdir(parents=True, exist_ok=True)
        pre = vivado_prefix()
        check_returncode(run_cmd(f"{pre}cd build/lab01 && vivado -mode batch -source ../../scripts/fpga.tcl -tclargs decoder2_4", shell=True))
    elif lab.id in ("lab02", "lab03"):
        require_materials(lab)
        pre = vivado_prefix()
        check_returncode(run_cmd(f"{pre}bash scripts/video.sh {lab.id}", shell=True))
    elif lab.id in ("lab04", "lab05", "lab06", "lab07"):
        check_returncode(run_cmd(["bash", "scripts/asic.sh", lab.id, lab.top]))
    elif lab.id in ("lab08", "lab09"):
        require_materials(lab)
        check_returncode(run_cmd(["bash", "scripts/vcs-lab.sh", lab.id]))
    elif lab.id == "lab10":
        check_returncode(run_cmd(["bash", "codebase/lab10/run.sh"]))


def run_one_lab(lab: Lab, env: dict[str, str] | None = None) -> None:
    print(f"\n==================== {lab.id} · {lab.desc} ({lab.top}) ====================", flush=True)
    if lab.id == "lab01":
        check_returncode(run_cmd(["bash", "scripts/sim.sh", "lab01"]))
        pre = vivado_prefix()
        check_returncode(run_cmd(f"{pre}cd build/lab01 && vivado -mode batch -source ../../scripts/fpga.tcl -tclargs decoder2_4", shell=True))
    elif lab.id == "lab02":
        check_returncode(run_cmd(["bash", "scripts/sim.sh", "lab02"]))
        require_materials(lab)
        pre = vivado_prefix()
        check_returncode(run_cmd(f"{pre}bash scripts/video.sh lab02 && {pre}bash scripts/video-sim.sh lab02", shell=True))
    elif lab.id == "lab03":
        require_materials(lab)
        pre = vivado_prefix()
        check_returncode(run_cmd(f"{pre}bash scripts/video.sh lab03 && {pre}bash scripts/video-sim.sh lab03", shell=True))
    elif lab.id == "lab04":
        require_materials(lab)
        check_returncode(run_cmd(["bash", "codebase/lab04/run.sh"]))
    elif lab.id in ("lab05", "lab06", "lab07"):
        require_materials(lab)
        check_returncode(run_cmd(["bash", "scripts/rtl.sh", lab.id]))
    elif lab.id in ("lab08", "lab09"):
        require_materials(lab)
        check_returncode(run_cmd(["bash", "scripts/vcs-lab.sh", lab.id]))
        check_returncode(run_cmd(["bash", "scripts/coverage.sh", lab.id]))
    elif lab.id == "lab10":
        check_returncode(run_cmd(["bash", "codebase/lab10/run.sh"], env=env))


def cmd_run(args) -> None:
    lab = resolve_lab(args.target, args.cwd)
    assert lab is not None
    run_one_lab(lab)


def cmd_run_group(args) -> None:
    grp = args.group.lower()
    if grp not in GROUPS:
        die(f"unknown group '{grp}'. Choose from: {', '.join(GROUPS)}")
    selected = [l for l in LABS if (l.group != "fpga" if grp == "open" else l.group == grp)]
    for lab in selected:
        run_one_lab(lab)


def cmd_mac16(args) -> None:
    vt = args.vt.lower()
    if vt not in ("lvt", "svt", "hvt"):
        die(f"unknown vt '{vt}'. Choose from: lvt, svt, hvt")
    lib = BUILD / "ics55" / f"{vt}_tt.lib"
    if not lib.is_file():
        check_returncode(run_cmd(["bash", "scripts/fetch-ics55.sh"]))
    run_one_lab(lookup_lab("lab10"), env={"CORE_LIB": str(lib)})


def print_sta_corner(lab: Lab, corner: str) -> None:
    rpt = BUILD / lab.id / f"sta-{corner}.rpt"
    if not rpt.is_file():
        die(f"{rpt.relative_to(ROOT)} not found — run `just run {lab.id}` first")
    text = rpt.read_text(errors="replace")
    print(f"\n--- {lab.id} ({lab.top}) · {corner.upper()} ({rpt.relative_to(ROOT)}) ---")
    for line in text.splitlines():
        if re.match(r"^(tns|wns|Startpoint:|Endpoint:|Path Group:|Path Type:|.*slack \((MET|VIOLATED)\)|.*VIOLATED|max slew|max cap|max fanout)", line):
            print(" ", line)


def cmd_sta(args) -> None:
    lab, corner = resolve_lab_and_extra(args.arg1, args.arg2, args.cwd, extra_values=CORNERS)
    assert lab is not None
    corner = (corner or "all").lower()
    if corner not in CORNERS:
        die(f"unknown corner '{corner}'. Choose from: {', '.join(CORNERS)}")

    if lab.id in ("lab01", "lab02", "lab03"):
        for fn in ("utilization.rpt", "board.rpt", "board-clocks.rpt", "timing.rpt"):
            p = BUILD / lab.id / fn
            if p.is_file():
                print(f"=== {p.relative_to(ROOT)} ===")
                lines = [l for l in p.read_text(errors="replace").splitlines()
                         if any(k in l for k in ("Slice LUTs*", "Slice Registers", "MMCME2", "OSERDESE2", "OBUFDS", "clk_out", "sys_clk", "WNS"))]
                for l in lines[:20]:
                    print(" ", l)
        return

    if lab.id in ("lab04", "lab05", "lab06", "lab07"):
        rpt = BUILD / lab.id / "budget.rpt"
        if not rpt.is_file():
            die(f"{rpt.relative_to(ROOT)} not found — run `just synth {lab.id}` first")
        print(f"=== {lab.id} ({lab.top}) · {rpt.relative_to(ROOT)} ===")
        for line in rpt.read_text(errors="replace").splitlines():
            if re.match(r"^(Startpoint:|Endpoint:|Path Group:|Path Type:|.*slack \()", line):
                print(" ", line)
        return

    # lab08..10: multi-corner STA
    clog = BUILD / lab.id / "closure.log"
    if corner == "all":
        if clog.is_file():
            print(f"=== {lab.id} ({lab.top}) · {clog.relative_to(ROOT)} ===")
            print(clog.read_text(errors="replace").rstrip())
        else:
            for c in ("tt", "ss", "ff"):
                print_sta_corner(lab, c)
    else:
        print_sta_corner(lab, corner)


def cmd_cov(args) -> None:
    lab = resolve_lab(args.target, args.cwd)
    assert lab is not None
    if lab.id not in ("lab08", "lab09"):
        die(f"coverage flow is defined for lab08 (i2c) and lab09 (cpu), not {lab.id}")
    require_materials(lab)
    check_returncode(run_cmd(["bash", "scripts/coverage.sh", lab.id]))
    cov_txt = BUILD / lab.id / ("course/sim/dut-coverage.txt" if lab.id == "lab08" else "course/dut-coverage.txt")
    if cov_txt.is_file():
        print(f"\n=== {cov_txt.relative_to(ROOT)} ===")
        print(cov_txt.read_text(errors="replace").rstrip())


def cmd_power(_args) -> None:
    tsv = BUILD / "lab10/power.tsv"
    if not tsv.is_file():
        die("build/lab10/power.tsv not found — run `just run mac` first")
    print("=== lab10 (mac16) · TT 1 GHz Gate-VCD Power (171 ns window) ===")
    print(tsv.read_text(errors="replace").rstrip())
    for i in (0, 1, 2):
        rpt = BUILD / f"lab10/power-{i}.rpt"
        if rpt.is_file():
            print(f"\n--- Scenario {i} breakdown ({rpt.relative_to(ROOT)}) ---")
            for line in rpt.read_text(errors="replace").splitlines():
                if re.match(r"^(Group|Sequential|Combinational|Clock|Total|vcd |unannotated )", line):
                    print(" ", line)


def parse_area(log_path: Path) -> str:
    if not log_path.is_file():
        return "—"
    m = re.findall(r"Chip area for module.*?:\s*([\d.]+)", log_path.read_text(errors="replace"))
    return f"{float(m[-1]):,.2f} µm²" if m else "—"


def parse_closure_slacks(lab_id: str) -> str:
    clog = BUILD / lab_id / "closure.log"
    if not clog.is_file():
        brpt = BUILD / lab_id / "budget.rpt"
        if brpt.is_file():
            sl = re.findall(r"([-\d.]+)\s+slack \((MET|VIOLATED)\)", brpt.read_text(errors="replace"))
            if sl:
                worst = min(sl, key=lambda x: float(x[0]))
                return f"budget {float(worst[0]):+.2f} ns ({worst[1]})"
        return "—"
    t = clog.read_text(errors="replace")
    ss = re.search(r"closed ss .*?\n.*?^(?:clk|CLK) max ([-\d.]+)", t, re.M | re.S)
    ff = re.search(r"closed ff .*?\n(?:.*?\n){1,3}^(?:clk|CLK) min ([-\d.]+)", t, re.M)
    parts = []
    if ss:
        parts.append(f"SS_su {float(ss.group(1)):+.3f}ns")
    if ff:
        parts.append(f"FF_hd {float(ff.group(1)):+.3f}ns")
    return " / ".join(parts) if parts else "ok"


def cmd_summary(_args) -> None:
    print(f"{'LAB':<6} {'TOP':<16} {'CLOCK':<10} {'AREA / LUT':<16} {'TIMING / STA':<30} STATUS")
    print("-" * 98)
    for l in LABS:
        d = BUILD / l.id
        if l.group == "fpga":
            rpt = d / ("board.rpt" if (d / "board.rpt").is_file() else "utilization.rpt")
            area = "—"
            if rpt.is_file():
                m = re.search(r"\|\s*Slice LUTs\*\s*\|\s*(\d+)", rpt.read_text(errors="replace"))
                if m:
                    area = f"{m.group(1)} LUTs"
            status = "PASS" if ((d / "sim.log").is_file() or (d / "link.log").is_file()) else "not built"
            timing = "FPGA OOC/BD" if rpt.is_file() else "—"
        else:
            log = d / ("closed.log" if (d / "closed.log").is_file() else "synth.log")
            area = parse_area(log)
            timing = parse_closure_slacks(l.id)
            if l.id == "lab10" and (d / "power.tsv").is_file():
                rows = [r.split("\t") for r in (d / "power.tsv").read_text().splitlines()[1:] if r.strip()]
                worst_p = max(float(r[3]) for r in rows) if rows else 0.0
                status = f"6/6, {worst_p:.1f} µW"
            elif (d / "gate.log").is_file():
                status = "RTL+Gate PASS"
            elif (d / "spec.log").is_file():
                status = "Spec+Synth PASS"
            else:
                status = "not built"
        print(f"{l.id:<6} {l.top:<16} {l.clock:<10} {area:<16} {timing:<30} {status}")


def cmd_wave(args) -> None:
    lab, vcd_name = resolve_lab_and_extra(args.arg1, args.arg2, args.cwd)
    assert lab is not None
    vcd_base = (vcd_name or lab.default_vcd).removesuffix(".vcd")
    vcd_path = BUILD / lab.id / f"{vcd_base}.vcd"
    if not vcd_path.is_file():
        avail = sorted(p.name for p in (BUILD / lab.id).glob("*.vcd")) if (BUILD / lab.id).exists() else []
        die(f"{vcd_path.relative_to(ROOT)} not found. Available in build/{lab.id}: {', '.join(avail) or 'none (run simulation first)'}")
    if not shutil.which("gtkwave"):
        die("gtkwave not found in PATH")
    check_returncode(run_cmd(["gtkwave", str(vcd_path)]))


def cmd_schematic(args) -> None:
    lab = resolve_lab(args.target, args.cwd)
    assert lab is not None
    candidates = [BUILD / lab.id / "rtl.svg", BUILD / lab.id / "timer.svg"]
    svg = next((p for p in candidates if p.is_file()), None)
    if svg is None:
        die(f"no schematic SVG found under build/{lab.id}/ — run `just run {lab.id}` first")
    opener = shutil.which("xdg-open")
    if opener:
        check_returncode(run_cmd([opener, str(svg)]))
    else:
        print(svg)


def cmd_check_docs(_args) -> None:
    files = [ROOT / "README.md"] + sorted((ROOT / "docs").rglob("*.md"))
    broken = []
    for f in files:
        text = f.read_text(encoding="utf-8", errors="replace")
        for m in re.finditer(r"\[[^\]]+\]\(([^)]+)\)", text):
            target = m.group(1).strip()
            if target.startswith(("http://", "https://", "mailto:", "#")):
                continue
            rel = target.split("#")[0]
            if not rel:
                continue
            if not (f.parent / rel).resolve().exists():
                broken.append((str(f.relative_to(ROOT)), target))
    print(f"Checked {len(files)} markdown files, broken relative links: {len(broken)}")
    for src, tgt in broken:
        print(f"  BROKEN: {src} -> {tgt}")
    sys.exit(1 if broken else 0)


def cmd_clean(args) -> None:
    lab = resolve_lab(args.target, args.cwd, required=False)
    if lab is not None:
        d = BUILD / lab.id
        if d.exists():
            shutil.rmtree(d)
            print(f"Removed {d.relative_to(ROOT)}")
        else:
            print(f"Already clean: build/{lab.id}")
        return
    removed = []
    for l in LABS:
        d = BUILD / l.id
        if d.exists():
            shutil.rmtree(d)
            removed.append(l.id)
    print(f"Cleaned lab builds: {', '.join(removed) or 'none'} (preserved build/ics55 and build/sta-power)")


def main() -> None:
    p = argparse.ArgumentParser(prog="lab.py")
    p.add_argument("--cwd", default=os.getcwd())
    sub = p.add_subparsers(dest="cmd", required=True)

    sub.add_parser("labs").set_defaults(fn=cmd_labs)
    sub.add_parser("doctor").set_defaults(fn=cmd_doctor)
    sub.add_parser("power").set_defaults(fn=cmd_power)
    sub.add_parser("summary").set_defaults(fn=cmd_summary)
    sub.add_parser("check-docs").set_defaults(fn=cmd_check_docs)

    for name, fn in [("run", cmd_run), ("sim", cmd_sim), ("lint", cmd_lint),
                     ("synth", cmd_synth), ("cov", cmd_cov), ("schematic", cmd_schematic), ("clean", cmd_clean)]:
        sp = sub.add_parser(name)
        sp.add_argument("target", nargs="?", default=None)
        sp.set_defaults(fn=fn)

    sp_grp = sub.add_parser("run-group")
    sp_grp.add_argument("group")
    sp_grp.set_defaults(fn=cmd_run_group)

    sp_mac = sub.add_parser("mac16")
    sp_mac.add_argument("vt", nargs="?", default="lvt")
    sp_mac.set_defaults(fn=cmd_mac16)

    for name, fn in [("sta", cmd_sta), ("wave", cmd_wave)]:
        sp = sub.add_parser(name)
        sp.add_argument("arg1", nargs="?", default=None)
        sp.add_argument("arg2", nargs="?", default=None)
        sp.set_defaults(fn=fn)

    args = p.parse_args()
    args.fn(args)


if __name__ == "__main__":
    main()
