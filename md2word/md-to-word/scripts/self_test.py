"""End-to-end structural checks, including strict error and overwrite behavior."""
from pathlib import Path
import io
import subprocess
import sys
import tempfile
import zipfile
from lxml import etree
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
workspace = tempfile.TemporaryDirectory(prefix='md2word-test-')
example = Path(workspace.name) / '中文 示例'
example.mkdir()
im = Image.new('RGB', (1000, 300), 'white')
draw = ImageDraw.Draw(im)
draw.rectangle((50, 75, 300, 225), outline='navy', width=4)
draw.line((300, 150, 700, 150), fill='navy', width=4)
draw.rectangle((700, 75, 950, 225), outline='navy', width=4)
im.save(example / 'diagram.png')
source = example / 'sample.md'
source.write_text(r'''# 中文排版与公式转换验证

中文正文与 English 混排，**加粗**、*斜体*和 `code`。行内公式 $x_i^2+\alpha=\frac{1}{2}$。

## 独立公式

$$
\int_0^1 x^2\,dx=\frac{1}{3}
$$

$$
A=\begin{bmatrix}1&2\\3&4\end{bmatrix}
$$

$$
\sum_{k=1}^{n} k=\frac{n(n+1)}{2}
$$

$$
f(x)=\begin{cases}x^2 & x>0\\0 & x\leq 0\end{cases}
$$

## 表格

| 参数 | 公式 | 说明 |
| :--- | :---: | --- |
| 系数 | $\alpha=0.5$ | 中文自动换行与表格内公式 |
| 向量 | $\mathbf{x}$ | 可编辑 Word 公式 |

## 图片与列表

![本地示意图](diagram.png)

3. 第三个条目
4. 第四个条目
   - 嵌套条目

[示例链接](https://example.com)

```python
print("中文代码")
```
''', encoding='utf-8')
cmd = [sys.executable, str(ROOT / 'scripts/md_to_word.py')]
subprocess.run(cmd + [str(source), '--overwrite'], check=True)
docx = source.with_suffix('.docx')
with zipfile.ZipFile(docx) as package:
    root = etree.fromstring(package.read('word/document.xml'))
    ns = {'w': 'http://schemas.openxmlformats.org/wordprocessingml/2006/main',
          'm': 'http://schemas.openxmlformats.org/officeDocument/2006/math'}
    assert len(root.findall('.//m:oMath', ns)) == 7
    assert root.find('.//m:f', ns) is not None
    assert root.find('.//m:m', ns) is not None
    assert len(root.findall('.//w:tbl', ns)) == 1
    assert len([n for n in package.namelist() if n.startswith('word/media/')]) == 1
    assert root.find('.//w:numPr', ns) is not None
    assert '中文正文' in ''.join(root.itertext())
before = docx.read_bytes()
assert subprocess.run(cmd + [str(source)], capture_output=True).returncode != 0
assert docx.read_bytes() == before
with tempfile.TemporaryDirectory() as folder:
    bad = Path(folder) / 'bad.md'
    bad.write_text('![missing](missing.png)', encoding='utf-8')
    assert subprocess.run(cmd + [str(bad)], capture_output=True).returncode == 2
    assert not bad.with_suffix('.docx').exists()
    bad.write_text(r'$\notarealcommand{x}$', encoding='utf-8')
    assert subprocess.run(cmd + [str(bad)], capture_output=True).returncode == 2
print('PASS: formulas, matrix, table, image, numbering, overwrite protection, missing-image and unsupported-formula failures.')

# Distinct pages exercise selection and make blank/duplicate page exports detectable.
diagram = example / '流程 图.drawio'
pages = []
for number, color in enumerate(('#ff0000', '#0000ff'), 1):
    pages.append(f'''<diagram name="第{number}页"><mxGraphModel><root>
    <mxCell id="0"/><mxCell id="1" parent="0"/>
    <mxCell id="2" value="&lt;b&gt;中文流程 {number}&lt;/b&gt;" style="rounded=1;html=1;fillColor={color};" vertex="1" parent="1">
    <mxGeometry x="20" y="20" width="160" height="70" as="geometry"/></mxCell>
    </root></mxGraphModel></diagram>''')
diagram.write_text('<mxfile>' + ''.join(pages) + '</mxfile>', encoding='utf-8')
for page, channel in [(1, 0), (2, 2)]:
    png = example / f'page-{page}.png'
    subprocess.run(cmd + [str(diagram), '--page', str(page), '-o', str(png)], check=True)
    with Image.open(png) as picture:
        colors = picture.convert('RGB').getdata()
        assert sum(pixel[channel] > 200 and pixel[2-channel] < 60 for pixel in colors) > 1000
svg = example / 'page-2.svg'
subprocess.run(cmd + [str(diagram), '--page', '2', '-o', str(svg)], check=True)
assert etree.parse(str(svg)).xpath('//*[local-name()="path"]')
note = example / '流程.md'
note.write_text('![流程](流程%20图.drawio#page=2)', encoding='utf-8')
for fmt in ('svg', 'png'):
    out = example / f'图-{fmt}.docx'
    subprocess.run(cmd + [str(note), '--drawio-format', fmt, '-o', str(out)], check=True)
    with zipfile.ZipFile(out) as package:
        document = etree.fromstring(package.read('word/document.xml'))
        rels = etree.fromstring(package.read('word/_rels/document.xml.rels'))
        targets = {r.get('Id'): 'word/' + r.get('Target') for r in rels}
        embed = '{http://schemas.openxmlformats.org/officeDocument/2006/relationships}embed'
        preview = document.xpath('//*[local-name()="blip"]')[0]
        with Image.open(io.BytesIO(package.read(targets[preview.get(embed)]))) as actual, Image.open(example / 'page-2.png') as expected:
            assert actual.size == expected.size
            assert actual.convert('RGB').tobytes() == expected.convert('RGB').tobytes()
        vectors = document.xpath('//*[local-name()="svgBlip"]')
        assert len(vectors) == int(fmt == 'svg')
        if vectors:
            vector = etree.fromstring(package.read(targets[vectors[0].get(embed)]))
            assert vector.xpath('//*[local-name()="path"]')
print('PASS: headless draw.io, two pages, standalone PNG/SVG, embedded SVG relationship and PNG fallback.')
