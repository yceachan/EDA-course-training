"""Extract only the course simulation inputs into the ignored build directory."""
from pathlib import Path
from sys import argv
from zipfile import ZipFile

dest = Path(__file__).resolve().parents[1] / 'build/lab03/vendor'
dest.mkdir(parents=True, exist_ok=True)
edits = {
    'uii2c.v': [
        (b"reg iic_busy = 1'b0;", b"initial iic_busy = 1'b0;"),
        (b"output [RMEN_LEN*8-1'b1:0]rd_data", b"output reg [RMEN_LEN*8-1'b1:0]rd_data"),
        (b"reg [RMEN_LEN*8-1'b1:0] rd_data = 0;", b"initial rd_data = 0;"),
    ],
    'uicfg7611.v': [
        (b'wire ic_busy;', b'wire iic_busy;'),
        (b'wire [23:0] REG_DATA;', b'wire [31:0] REG_DATA;'),
    ],
}
with ZipFile(argv[1]) as archive:
    for name in ('ui7611reg.v', 'uidelay.v', 'uii2c.v', 'uicfg7611.v'):
        data = archive.read('Vivado/HDMI输入输出工程文件/' + name)
        for old, new in edits.get(name, []):
            if data.count(old) != 1:
                raise ValueError(f'{name}: unexpected course source revision at {old!r}')
            data = data.replace(old, new)
        (dest / name).write_bytes(data)
