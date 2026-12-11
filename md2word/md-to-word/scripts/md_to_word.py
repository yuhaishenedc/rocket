"""Offline Markdown -> DOCX. No Pandoc, Office automation, or network calls."""
import argparse
import io
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile
from urllib.parse import unquote, urlsplit

from docx import Document
from docx.shared import Cm, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement, parse_xml
from docx.oxml.ns import qn
from docx.opc.constants import RELATIONSHIP_TYPE as RT
from docx.opc.part import Part
from PIL import Image, ImageOps
from markdown_it import MarkdownIt
from mdit_py_plugins.dollarmath import dollarmath_plugin
from mdit_py_plugins.front_matter import front_matter_plugin
from latex2mathml.converter import convert as latex_to_mathml
import mathml2omml
from lxml import etree


def font(style, east, size, latin='Times New Roman'):
    style.font.name = latin
    style.font.size = Pt(size)
    style.element.get_or_add_rPr().get_or_add_rFonts().set(qn('w:eastAsia'), east)


def render_drawio(source, page, formats):
    runtime = Path(__file__).resolve().parents[1] / '.drawio'
    if not (runtime / 'app/drawio').is_file():
        raise ValueError('请先运行新版 install-offline.sh 安装 draw.io。')
    if not source.is_file():
        raise ValueError(f'找不到图源文件 {source}')
    with tempfile.TemporaryDirectory(prefix='md2word-drawio-') as folder:
        work = Path(folder)
        pdf = work / 'diagram.pdf'
        env = os.environ.copy()
        env.update(HOME=folder, XDG_CONFIG_HOME=folder, XDG_CACHE_HOME=folder,
                   XDG_DATA_HOME=folder, LD_LIBRARY_PATH=str(runtime / 'lib'),
                   FONTCONFIG_FILE=str(runtime / 'fonts.conf'), DRAWIO_DISABLE_UPDATE='true')
        def run(command):
            result = subprocess.run(command, cwd=work, env=env, capture_output=True, timeout=120)
            if result.returncode:
                detail = (result.stdout + result.stderr).decode(errors='replace')
                raise ValueError(detail[-3000:] or f'{command[0]} exited {result.returncode}')

        run([runtime / 'app/drawio', '--ozone-platform=headless', '--disable-gpu',
             '--disable-setuid-sandbox', '--disable-dev-shm-usage', '-x', '-f', 'pdf',
             '--crop', '-p', str(page), '-o', pdf, source])
        if not pdf.is_file():
            raise ValueError(f'draw.io 未能导出第 {page} 页')
        images = {}
        for fmt in formats:
            target = work / f'rendered.{fmt}'
            options = ['-png', '-singlefile', '-r', '288', pdf, target.with_suffix('')] if fmt == 'png' else ['-svg', pdf, target]
            run([runtime / 'bin/pdftocairo', *options])
            images[fmt] = target.read_bytes()
        return images


class Converter:
    def __init__(self, source, cjk_font='宋体', drawio_format='svg'):
        self.source = source
        self.drawio_format = drawio_format
        self.diagrams = {}
        self.doc = Document()
        self.warnings = []
        self.counts = dict(formulas=0, images=0, tables=0)
        s = self.doc.sections[0]
        s.page_width, s.page_height = Cm(21), Cm(29.7)
        s.top_margin = s.bottom_margin = Cm(2.5)
        s.left_margin = s.right_margin = Cm(2.5)
        self.width = s.page_width - s.left_margin - s.right_margin
        self.height = s.page_height - s.top_margin - s.bottom_margin
        for name in ('Normal', 'List Bullet', 'List Number'):
            st = self.doc.styles[name]
            font(st, cjk_font, 11)
            st.paragraph_format.line_spacing = 1.35
            st.paragraph_format.space_after = Pt(6)
            st.paragraph_format.widow_control = True
        for level in range(1, 7):
            st = self.doc.styles[f'Heading {level}']
            font(st, '黑体', [18, 15, 13, 12, 11, 11][level-1])
            st.font.color.rgb = RGBColor(0, 0, 0)
            st.paragraph_format.keep_with_next = True
            st.paragraph_format.space_before = Pt(12)
            st.paragraph_format.space_after = Pt(6)
        self.md = MarkdownIt('commonmark', {'html': False}).enable('table').enable('strikethrough')
        self.md.use(dollarmath_plugin, allow_space=False, allow_digits=False)
        self.md.use(front_matter_plugin)

    def warn(self, message):
        self.warnings.append(message)

    def math(self, p, tex, block=False):
        try:
            mathml = latex_to_mathml(tex, display='block' if block else 'inline')
            tree = etree.fromstring(mathml.encode())
            # Unknown commands can otherwise become misleading literal identifiers.
            if any((el.text or '').startswith('\\') for el in tree.iter()):
                raise ValueError('unresolved LaTeX command')
            xml = mathml2omml.convert(mathml)
            wrapper = parse_xml('<root xmlns:m="http://schemas.openxmlformats.org/officeDocument/2006/math">' + xml + '</root>')
            for el in list(wrapper):
                p._p.append(el)
            if block:
                p.alignment = WD_ALIGN_PARAGRAPH.CENTER
            self.counts['formulas'] += 1
        except Exception as exc:
            p.add_run(f'[公式未转换: {tex}]').font.color.rgb = RGBColor(192, 0, 0)
            self.warn(f'Formula {tex!r}: {exc}')

    def picture(self, p, src, alt, width):
        try:
            if urlsplit(src).scheme or src.startswith('//'):
                raise ValueError('offline conversion requires a local image')
            path = (self.source.parent / unquote(src)).resolve()
            svg = None
            density = 96
            parsed = urlsplit(src)
            if Path(unquote(parsed.path)).suffix.lower() == '.drawio':
                path = (self.source.parent / unquote(parsed.path)).resolve()
                page = 1
                if parsed.fragment:
                    match = re.fullmatch(r'page=([1-9][0-9]*)', parsed.fragment)
                    if not match:
                        raise ValueError('图页写法为 diagram.drawio#page=2')
                    page = int(match[1])
                key = (path, page)
                if key not in self.diagrams:
                    formats = ['png', 'svg'] if self.drawio_format == 'svg' else ['png']
                    self.diagrams[key] = render_drawio(path, page, formats)
                diagram = self.diagrams[key]
                svg = diagram.get('svg')
                path = io.BytesIO(diagram['png'])
                density = 288
            with Image.open(path) as original:
                im = ImageOps.exif_transpose(original)
                w, h = im.size
                if not w or not h:
                    raise ValueError('empty image')
                buf = io.BytesIO()
                im.convert('RGBA' if 'A' in im.getbands() else 'RGB').save(buf, 'PNG')
            buf.seek(0)
            desired = min(int(width), int(Cm(w / density * 2.54)))
            desired = min(desired, int(self.height * .85 * w / h))
            shape = p.add_run().add_picture(buf, width=desired)
            shape._inline.docPr.set('descr', alt)
            if svg:
                part = Part(p.part.package.next_partname('/word/media/diagram%d.svg'),
                            'image/svg+xml', svg, p.part.package)
                rel = p.part.relate_to(part, RT.IMAGE)
                blip = shape._inline.xpath('.//a:blip')[0]
                ext_list = OxmlElement('a:extLst')
                ext = OxmlElement('a:ext')
                ext.set('uri', '{96DAC541-7B7A-43D3-8B79-37D633B846F1}')
                ns = 'http://schemas.microsoft.com/office/drawing/2016/SVG/main'
                etree.SubElement(ext, f'{{{ns}}}svgBlip', nsmap={'asvg': ns}).set(qn('r:embed'), rel)
                ext_list.append(ext)
                blip.append(ext_list)
            self.counts['images'] += 1
        except Exception as exc:
            p.add_run(f'[图片未转换: {alt or src}]')
            self.warn(f'Image {src!r}: {exc}')

    def inline(self, p, children, width=None):
        bold = italic = strike = False
        link = None
        for t in children or []:
            kind = t.type
            if kind in ('strong_open', 'strong_close'):
                bold = kind.endswith('open')
            elif kind in ('em_open', 'em_close'):
                italic = kind.endswith('open')
            elif kind in ('s_open', 's_close'):
                strike = kind.endswith('open')
            elif kind == 'link_open':
                link = OxmlElement('w:hyperlink')
                link.set(qn('r:id'), p.part.relate_to(t.attrGet('href'), RT.HYPERLINK, is_external=True))
                p._p.append(link)
            elif kind == 'link_close':
                link = None
            elif kind in ('math_inline', 'math_inline_double'):
                self.math(p, t.content)
            elif kind == 'image':
                self.picture(p, t.attrGet('src'), t.content, width or self.width)
            elif kind in ('softbreak', 'hardbreak'):
                p.add_run(' ' if kind == 'softbreak' else '\n')
            elif kind in ('text', 'code_inline', 'html_inline'):
                run = p.add_run(t.content)
                run.bold, run.italic, run.font.strike = bold, italic, strike
                if kind == 'code_inline':
                    run.font.name = 'Consolas'
                    run.font.size = Pt(10)
                if link is not None:
                    run.font.color.rgb = RGBColor(0, 80, 160)
                    run.underline = True
                    link.append(run._r)
            else:
                self.warn(f'Unsupported inline token: {kind}')
                if t.content:
                    p.add_run(t.content)

    def table(self, tokens):
        rows, row, cell, alignments = [], [], [], []
        for t in tokens:
            if t.type == 'tr_open':
                row = []
            elif t.type in ('th_open', 'td_open'):
                cell = []
                alignments.append(t.attrGet('style') or '')
            elif t.type == 'inline':
                cell = t.children
            elif t.type in ('th_close', 'td_close'):
                row.append(cell)
            elif t.type == 'tr_close':
                rows.append(row)
        cols = max(map(len, rows))
        table = self.doc.add_table(rows=len(rows), cols=cols)
        table.style = 'Table Grid'
        table.autofit = False
        width = self.width // cols
        for col in table.columns:
            col.width = width
        props = table._tbl.tblPr
        props.find(qn('w:tblW')).set(qn('w:w'), str(self.width // 635))
        props.find(qn('w:tblW')).set(qn('w:type'), 'dxa')
        idx = 0
        for i, contents in enumerate(rows):
            trpr = table.rows[i]._tr.get_or_add_trPr()
            if i == 0:
                trpr.append(OxmlElement('w:tblHeader'))
            for j, children in enumerate(contents):
                cell = table.cell(i, j)
                cell.width = width
                p = cell.paragraphs[0]
                p.paragraph_format.space_after = Pt(4)
                self.inline(p, children, width - Cm(.4))
                if 'center' in alignments[idx]:
                    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
                elif 'right' in alignments[idx]:
                    p.alignment = WD_ALIGN_PARAGRAPH.RIGHT
                idx += 1
                if i == 0:
                    shade = OxmlElement('w:shd')
                    shade.set(qn('w:fill'), 'E8EEF4')
                    cell._tc.get_or_add_tcPr().append(shade)
                    for run in p.runs:
                        run.bold = True
        self.doc.add_paragraph().paragraph_format.space_after = Pt(0)
        self.counts['tables'] += 1

    def numbering(self, ordered, start=1):
        root = self.doc.part.numbering_part.element
        aid = max([int(x.get(qn('w:abstractNumId'))) for x in root.findall(qn('w:abstractNum'))] + [-1]) + 1
        nid = max([int(x.get(qn('w:numId'))) for x in root.findall(qn('w:num'))] + [0]) + 1
        a = OxmlElement('w:abstractNum'); a.set(qn('w:abstractNumId'), str(aid))
        lvl = OxmlElement('w:lvl'); lvl.set(qn('w:ilvl'), '0')
        for tag, value in [('start', str(start)), ('numFmt', 'decimal' if ordered else 'bullet'), ('lvlText', '%1.' if ordered else '•')]:
            el = OxmlElement('w:' + tag); el.set(qn('w:val'), value); lvl.append(el)
        a.append(lvl); root.append(a)
        n = OxmlElement('w:num'); n.set(qn('w:numId'), str(nid))
        ref = OxmlElement('w:abstractNumId'); ref.set(qn('w:val'), str(aid)); n.append(ref); root.append(n)
        return nid

    def convert(self, text):
        tokens = self.md.parse(text)
        p = None
        lists, items = [], []
        quote = 0
        i = 0
        while i < len(tokens):
            t = tokens[i]; kind = t.type
            if kind == 'table_open':
                end = i + 1
                while tokens[end].type != 'table_close':
                    end += 1
                self.table(tokens[i:end+1]); i = end
            elif kind in ('bullet_list_open', 'ordered_list_open'):
                lists.append(self.numbering(kind == 'ordered_list_open', int(t.attrGet('start') or 1)))
            elif kind in ('bullet_list_close', 'ordered_list_close'):
                lists.pop()
            elif kind == 'list_item_open':
                items.append(False)
            elif kind == 'list_item_close':
                items.pop()
            elif kind == 'blockquote_open':
                quote += 1
            elif kind == 'blockquote_close':
                quote -= 1
            elif kind in ('paragraph_open', 'heading_open'):
                p = self.doc.add_paragraph(style=f'Heading {t.tag[1:]}' if kind == 'heading_open' else 'Normal')
                if lists:
                    p.paragraph_format.left_indent = Cm(.65 * len(lists))
                    if items and not items[-1]:
                        props = p._p.get_or_add_pPr().get_or_add_numPr()
                        props.get_or_add_ilvl().val = 0
                        props.get_or_add_numId().val = lists[-1]
                        p.paragraph_format.first_line_indent = Cm(-.4)
                        items[-1] = True
                if quote:
                    p.paragraph_format.left_indent = Cm(.7 * quote)
            elif kind == 'inline':
                if p is None:
                    p = self.doc.add_paragraph()
                self.inline(p, t.children)
            elif kind in ('paragraph_close', 'heading_close'):
                p = None
            elif kind.startswith('math_block'):
                self.math(self.doc.add_paragraph(), t.content, True)
            elif kind in ('fence', 'code_block'):
                cp = self.doc.add_paragraph()
                cp.paragraph_format.line_spacing = 1
                run = cp.add_run(t.content.rstrip('\n'))
                run.font.name = 'Consolas'; run.font.size = Pt(9)
                if t.info.strip() in ('mermaid', 'tikz'):
                    self.warn(f'{t.info} preserved as code, not rendered.')
            elif kind == 'hr':
                self.doc.add_paragraph('—' * 12)
            elif kind == 'front_matter':
                pass
            else:
                self.warn(f'Unsupported block token: {kind}')
            i += 1
        if re.search(r'!?\[\[|\[![A-Za-z]+\]', text):
            self.warn('Obsidian wikilinks/embeds/callouts remain literal; convert them to standard Markdown first.')
        return self.doc


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path)
    parser.add_argument('-o', '--output', type=Path)
    parser.add_argument('--font', default='宋体')
    parser.add_argument('--drawio-format', choices=['svg', 'png'], default='svg',
                        help='Embedded drawing format (SVG includes a PNG preview).')
    parser.add_argument('--page', type=int, default=1, help='Page for standalone .drawio export.')
    parser.add_argument('--overwrite', action='store_true')
    parser.add_argument('--allow-warnings', action='store_true', help='Save with visible placeholders and a warnings report.')
    args = parser.parse_args()
    source = args.source.resolve()
    if source.suffix.lower() == '.drawio':
        target = (args.output or source.with_suffix('.svg')).resolve()
        fmt = target.suffix.lower().lstrip('.')
        if fmt not in ('svg', 'png') or args.page < 1:
            parser.error('图像输出扩展名须为 .svg 或 .png，页码从 1 开始。')
        if target.exists() and not args.overwrite:
            parser.error('输出已存在，可使用 --overwrite。')
        try:
            data = render_drawio(source, args.page, [fmt])[fmt]
            target.parent.mkdir(parents=True, exist_ok=True)
            with tempfile.TemporaryDirectory(dir=target.parent) as folder:
                staged = Path(folder) / 'image'
                staged.write_bytes(data)
                if args.overwrite:
                    os.replace(staged, target)
                else:
                    with target.open('xb') as stream:
                        stream.write(data)
        except (ValueError, OSError, subprocess.TimeoutExpired) as exc:
            parser.exit(2, f'图像导出失败: {exc}\n')
        print(target)
        return 0
    output = (args.output or source.with_suffix('.docx')).resolve()
    if not source.is_file() or source.suffix.lower() not in ('.md', '.markdown'):
        parser.error('Input must be an existing Markdown file.')
    if output.suffix.lower() != '.docx':
        parser.error('Output must end in .docx.')
    report = output.with_suffix('.conversion.json')
    if not args.overwrite and (output.exists() or report.exists()):
        parser.error('Output/report exists; choose another path or use --overwrite.')
    converter = Converter(source, args.font, args.drawio_format)
    doc = converter.convert(source.read_text(encoding='utf-8-sig'))
    if converter.warnings and not args.allow_warnings:
        parser.exit(2, 'No output written. Resolve these issues or use --allow-warnings:\n' + '\n'.join(converter.warnings) + '\n')
    output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=output.parent) as folder:
        staged = Path(folder) / 'output.docx'
        doc.save(staged)
        if args.overwrite:
            os.replace(staged, output)
        else:
            with output.open('xb') as target:
                target.write(staged.read_bytes())
    report.write_text(json.dumps(dict(source=str(source), output=str(output), **converter.counts,
                                     warnings=converter.warnings, visual_qa='not performed'), ensure_ascii=False, indent=2), encoding='utf-8')
    print(str(output))
    print(json.dumps(converter.counts))
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
