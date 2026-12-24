"""Draw labels on the screenshots:  python3 docs/figures/annotate.py [part of a name]
Reads docs/figures/raw/<chapter>_<name>.png, writes docs/<chapter folder>/images/<name>.png (needs Pillow).
To translate the pictures, change the texts in A and run it again."""
import glob, math, os, sys
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); EDGE = INK = (0, 0, 0); FILL = (255, 255, 255)
FONTS = [os.environ.get('LABEL_FONT', ''), 'times.ttf', 'LiberationSerif-Regular.ttf', 'DejaVuSerif.ttf', '/usr/share/fonts/dejavu/DejaVuSerif.ttf']

def font(size):
    for f in FONTS:
        try: return ImageFont.truetype(f, size)
        except (IOError, OSError): pass
    raise SystemExit('no font found: set LABEL_FONT to a .ttf file')

# ('n', x, y, text, (tx, ty), ...)  label with its centre at x, y and an arrow to every target
# ('b', x1, y1, x2, y2)             box        ('h', x1, x2, y, text)  length with arrows at both ends
# ('v', x, y1, y2)                  dashed vertical line
# session -> folder in docs
PART = {'01': '01', '02': '01', '03': '01', '04': '01', '05': '02', '06': '02', '07': '02', '08': '02', '09': '03', '10': '03', '11': '03', '12': '03',
        '13': '04', '14': '04', '15': '04', '16': '04', '17': '05', '18': '05', '19': '05', '20': '05'}

A = {
 '01_new_name': [('n', 420, 98, '1. the name', (150, 128)), ('n', 480, 270, '2. the folder work of the course', (215, 166))],
 '01_new_sources': [('n', 640, 330, 'the file is in the list', (715, 246)), ('n', 200, 330, 'click Add Files', (300, 385))],
 '01_add_file': [('n', 330, 200, 'click the file, then Open', (105, 94), (650, 352))],
 '01_new_board': [('n', 250, 110, '1. click Boards', (140, 168)), ('n', 560, 330, '2. type kv260', (240, 363)), ('n', 330, 560, '3. click the board', (175, 432))],
 '01_new_summary': [],
 '01_window': [('n', 150, 330, 'Flow Navigator:\nthe steps, from\ntop to bottom', (110, 145)), ('n', 560, 265, 'Sources: your files', (380, 222)), ('n', 1050, 470, 'Project Summary', (1050, 330)), ('n', 640, 710, 'Messages, reports and the Tcl Console, one tab for each', (360, 556), (275, 556))],
 '01_elaborated': [('n', 450, 440, '1. click here', (190, 523)), ('n', 1050, 470, '2. five gates, as in the code', (880, 420), (1070, 385))],
 '01_launch': [],
 '01_synth_done': [('n', 235, 118, 'choose this one', (150, 178))],
 '01_lut_schematic': [('n', 460, 290, '1. the schematic button', (292, 178)), ('n', 1130, 440, '2. all five gates are in this LUT', (1010, 385))],
 '01_lut_clicked': [('n', 1150, 450, '1. click the LUT', (1025, 372)), ('n', 480, 440, '2. open this tab', (590, 474))],
 '01_truth_table': [('n', 450, 170, 'one line for each input,\none bit of memory for each line', (105, 168)), ('n', 480, 30, 'the function that Vivado has found', (170, 72))],
 '01_find_lut': [('n', 480, 440, '1. click the LUT, then press F9', (365, 347)), ('n', 1060, 215, '2. here it is', (957, 286))],
 '01_slice': [('n', 480, 130, 'our LUT', (325, 205)), ('n', 130, 520, '8 LUTs', (270, 440), (270, 605)), ('n', 540, 345, 'multiplexers that\njoin LUTs', (445, 312), (485, 420)), ('n', 480, 575, 'the carry chain for adders', (480, 522)), ('n', 540, 730, '16 flip-flops', (630, 650), (630, 790))],
 '01_chip': [('n', 150, 400, 'the ARM processors', (242, 480)), ('n', 760, 60, 'our LUT', (606, 90)), ('n', 620, 820, 'the FPGA: columns of LUTs, DSPs and memories', (420, 700), (680, 700))],
 '01_start': [('n', 330, 160, 'click here', (130, 262))],
 '02_xdc_file': [],
 '02_add_sim': [('n', 560, 230, 'this time, choose the last one', (390, 172))],
 '02_missing_ps': [('n', 430, 60, 'this module does not exist yet', (245, 117)), ('n', 480, 215, 'both can be the top of a simulation', (190, 235), (218, 253))],
 '02_sim': [('n', 620, 640, 'the message of the testbench', (345, 636)), ('n', 1080, 90, 'the waves are behind this tab', (855, 133))],
 '02_wave': [('n', 330, 25, 'Zoom Fit', (184, 74)), ('h', 547, 623, 312, '5 cycles')],
 '02_new_bd': [('n', 310, 80, 'type ps', (215, 122))],
 '02_bd_empty': [('n', 830, 260, 'click the plus', (942, 178))],
 '02_add_ip': [('n', 230, 170, 'double-click', (150, 70))],
 '02_ps_added': [('n', 1150, 250, 'click here', (965, 204))],
 '02_automation': [],
 '02_ps_axi': [('n', 250, 520, '1. open this page', (80, 382)), ('n', 520, 330, '2. remove both ticks', (293, 349), (293, 372))],
 '02_ps_clock': [('n', 540, 160, 'tab Output Clocks', (330, 193)), ('n', 480, 640, 'the clock that we use', (400, 470))],
 '02_make_external': [('n', 540, 100, 'click the pin with the right button', (572, 199)), ('n', 200, 440, 'then Make External', (438, 398))],
 '02_bd_done': [('n', 1150, 230, 'Validate Design', (1050, 178)), ('n', 200, 45, 'Save', (66, 68))],
 '02_wrapper_menu': [('n', 440, 60, '1. right button', (152, 117)), ('n', 540, 160, '2. click here', (365, 198))],
 '02_wrapper': [],
 '02_bit_done': [],
 '02_implemented': [('n', 480, 560, 'the clock has 10 ns, and 7.589 ns are left', (655, 617)), ('n', 740, 250, 'the processor system is in use', (890, 372)), ('n', 1180, 300, 'our circuit', (957, 318)), ('n', 1080, 750, 'read this line first', (725, 709))],
 '04_save_as': [('n', 480, 105, 'the new name', (190, 138))],
 '04_catalog': [('n', 930, 20, '1. open the IP Catalog', (735, 44)), ('n', 330, 143, '2. type vio', (590, 143)), ('n', 330, 262, '3. double-click', (595, 262))],
 '04_vio_general': [('n', 560, 470, 'two of each', (440, 292), (440, 326))],
 '04_vio_in': [('n', 400, 250, '8 bits for total, 1 bit for led', (485, 165), (485, 195))],
 '04_vio_out': [('n', 330, 250, '1 bit for btn, 4 bits for step', (400, 165), (400, 195)), ('n', 650, 260, 'step starts with 1', (610, 196))],
 '04_top': [('n', 380, 165, 'bold means: this is the top', (120, 100))],
 '04_open_hw': [],
 '04_sleep': [('n', 660, 235, 'first the sleep, then the design', (535, 145), (250, 212))],
 '04_open_target': [('n', 400, 170, '1. Open target', (225, 52)), ('n', 560, 205, '2. Auto Connect', (735, 78))],
 '04_add_probes': [('n', 240, 262, 'click this line for all four', (75, 172))],
 '04_btn_menu': [('n', 180, 380, '1. right button on btn', (75, 185)), ('n', 180, 300, '2. choose this', (375, 250))],
 '04_led': [],
 '04_total': [('n', 560, 60, 'it changes twice in a second', (172, 132)), ('n', 560, 135, '1 + 1 + 1 + 5', (178, 157)), ('n', 560, 195, 'press here', (180, 180))],
 '03_new_menu': [('n', 620, 50, '1. click New', (836, 80)), ('n', 560, 215, '2. then Folder', (752, 184))],
 '03_rename': [('n', 330, 240, '1. tick the new folder', (36, 300)), ('n', 200, 200, '2. click Rename', (30, 92))],
 '03_files': [('n', 370, 196, 'the same name in front of .bit and .hwh', (102, 184), (102, 207))],
 '03_loaded': [('n', 500, 176, 'True: the design is in the FPGA', (135, 178)), ('n', 480, 50, 'Run, or Shift and Enter', (220, 71))],
 '03_clock': [('n', 480, 232, 'the clock from session 2', (150, 232)), ('n', 480, 300, 'half as fast, so the LED blinks half as fast', (155, 300)), ('n', 480, 385, 'after loading, everything starts from the beginning', (150, 372))],
 '02_hierarchy': [('n', 520, 180, 'now the module exists', (400, 236))],
  '05_top': [('n', 180, 155, '1', (300, 178)), ('n', 640, 465, '2', (520, 465))],
  '05_mux': [('n', 200, 200, 'pins of the chip', (375, 150)), ('n', 720, 500, 'four LUTs', (518, 510), (518, 380)), ('n', 640, 200, 'F7', (572, 252)), ('n', 720, 260, 'F8', (632, 345))],
  '05_add': [('n', 350, 60, 'LUTs for bits 0 to 7', (242, 95)), ('n', 560, 420, 'the carry chain:\n2 blocks with 8 bits', (338, 280), (398, 304)), ('n', 480, 560, 'LUTs for bits 8 to 15', (328, 540))],
  '05_delay': [('n', 330, 255, 'flip-flop 1', (400, 200)), ('n', 675, 250, '30 bits in one LUT', (675, 190)), ('n', 864, 240, 'flip-flop 32', (864, 180))],
  '05_runs': [('b', 1024, 66, 1088, 110)],
  '06_ooc': [('n', 200, 250, '1', (125, 212)), ('n', 860, 800, '2', (780, 750)), ('n', 560, 850, '3', (632, 880))],
  '06_mac': [('n', 190, 300, '2 flip-flops for clear', (185, 368), (275, 362)), ('n', 640, 110, 'the DSP', (565, 90))],
  '06_prop': [('b', 24, 188, 1080, 211), ('b', 24, 323, 1080, 346)],
  '06_mac_runs': [('b', 398, 64, 440, 134)],
  '06_async_runs': [('b', 450, 64, 494, 134)],
  '07_wave': [('b', 540, 196, 566, 238), ('b', 540, 286, 566, 326), ('b', 552, 332, 578, 370)],
  '07_sine': [('n', 330, 172, 'height = value', (408, 172))],
  '07_sync': [('n', 100, 300, 'one block', (155, 300))],
  '07_rst_runs': [('b', 116, 66, 178, 108)],
  '08_asic_path': [('b', 294, 62, 408, 106), ('b', 692, 62, 766, 106)],
  '08_fpga_runs': [('b', 126, 62, 338, 128)],
  '08_fpga_device': [('n', 420, 300, '16 DSPs', (530, 300)), ('n', 210, 40, 'the ARM processors', (210, 100))],
  '08_fir_wave': [('n', 215, 172, 'with disturbance', (400, 172)), ('n', 215, 222, 'after the filter', (400, 222)), ('n', 215, 272, '16 cycles later', (400, 272))],
  '09_no_clock': [('b', 422, 104, 446, 192)],
  '09_summary': [('b', 420, 105, 472, 126)],
  '09_paths': [('b', 302, 85, 414, 109), ('b', 740, 85, 954, 109)],
  '09_detail': [('n', 880, 60, 'the start and the end of the path', (722, 100), (726, 121)), ('n', 860, 212, '55 % of the time is in the wires', (432, 212)), ('b', 258, 424, 312, 628), ('b', 318, 424, 359, 628)],
  '09_device': [],
  '09_chain': [('n', 180, 330, 'x1_reg', (14, 235)), ('n', 560, 330, 'place_reg', (700, 205))],
  '09_summary5': [('b', 420, 105, 484, 166)],
  '09_false_path': [('b', 422, 104, 446, 192)],
  '10_pipe_summary': [('b', 418, 105, 472, 126)],
  '12_debug_nets': [('n', 860, 330, 'the clock of\nthese signals', (500, 330))],
  '12_debug_depth': [('n', 560, 146, 'the number of cycles', (315, 146))],
  '12_save_debug': [],
  '12_ila_sch': [('n', 160, 380, 'the ARM', (185, 275)), ('n', 210, 120, 'your circuit', (262, 160)), ('n', 640, 380, 'the ILA', (460, 312)), ('n', 730, 300, 'to JTAG', (590, 238))],
  '12_ila_window': [('n', 300, 130, 'the waves will be here', (390, 90)), ('n', 160, 220, 'start and stop', (78, 283)), ('n', 560, 220, 'when to stop the recording', (440, 254))],
  '12_ila_now': [('n', 560, 510, 'one step on the scale is one clock cycle')],
  '12_ila_trigger': [('b', 6, 100, 594, 122)],
  '12_ila_error': [('b', 808, 168, 908, 208), ('n', 640, 510, 'after 4c10 comes 4c12'), ('n', 960, 510, 'the trigger', (912, 480))],
  '12_ila_reason': [('b', 808, 120, 858, 480), ('n', 620, 510, 'FULL (0x10 = 16), and all four signals are 1', (806, 470))],
  '11_cdc_bad': [('n', 560, 190, 'from clk_a to clk_b: 8 bits, and none of them is safe', (228, 104), (905, 104))],
  '11_wiz_in': [('n', 180, 620, 'the clock that comes in', (240, 562)), ('n', 640, 460, 'the clock comes from inside the chip', (690, 548))],
  '11_wiz_out': [('n', 220, 270, 'what you want', (225, 165)), ('n', 480, 270, 'what you get', (335, 165))],
 '13_gcd_ps': [('n', 95, 380, '1. this page', (95, 308)), ('n', 700, 268, '2. this one stays on', (455, 268)), ('n', 700, 335, '3. take this one away', (455, 298))],
 '13_gcd_module': [],
 '13_gcd_block': [('n', 285, 225, 'the new name', (150, 280)), ('n', 590, 325, 'your module', (520, 285))],
 '13_gcd_auto': [('n', 150, 246, 'tick this box', (123, 141))],
 '13_gcd_bd': [('n', 760, 440, 'new: the AXI Interconnect', (746, 312)), ('n', 560, 510, 'new: a clean reset', (400, 455))],
 '13_gcd_address': [('n', 640, 260, 'the address of your circuit', (640, 178))],
 '13_gcd_run': [],
 '14_stream_wave': [('n', 850, 262, 'out_ready is 0, and in_ready too', (662, 185), (662, 340)), ('n', 860, 440, 'this word waits', (665, 408))],
 '15_dma_ps': [('n', 720, 383, 'switch this one on', (455, 383))],
 '15_dma_settings': [('n', 700, 124, '1. off', (482, 124)), ('n', 960, 263, '2. type 26', (692, 263))],
 '15_dma_streams': [('n', 540, 75, 'the pixels come from the memory', (540, 125)), ('n', 590, 300, 'and go back', (590, 222))],
 '15_dma_bd': [('n', 730, 60, 'for the registers', (532, 80)), ('n', 930, 100, 'for the pixels', (1012, 200))],
 '15_bright_small': [], '15_fog': [],
 '16_clock250': [('n', 78, 420, '1. this page', (78, 190)), ('n', 640, 262, '2. type 250', (440, 326))],
 '16_dma_wide': [('b', 206, 372, 322, 474), ('b', 972, 440, 1046, 474), ('n', 520, 390, 'follow by themselves', (705, 390), (705, 424))],
 '17_reader_dma': [('n', 500, 422, '8 bits', (326, 422))],
 '17_reader_run': [], '17_reader_wrong': [], '18_batch_run': [], '20_power_run': [],
 '18_fast_timing': [('b', 418, 100, 470, 124)],
 '19_fast16_timing': [('b', 418, 100, 470, 124)],
 '19_fast16_chip': [('n', 95, 200, 'the ARM', (158, 272)), ('n', 100, 475, 'the DMA and the rest', (212, 440))],
 '19_lanes_setting': [('n', 560, 270, '16 instead of 1', (400, 185))],
}

def colours(im, pts):
    """(line, edge): white on a dark background, black on a light one"""
    W, H = im.size; v = sorted(sum(im.getpixel((min(max(int(x), 0), W - 1), min(max(int(y), 0), H - 1)))) for x, y in pts)
    return (FILL, EDGE) if v[len(v) // 2] < 380 else (EDGE, FILL)

def arrow(im, d, a, b, w):
    c, e = colours(im, [(a[0] + (b[0] - a[0]) * k / 40., a[1] + (b[1] - a[1]) * k / 40.) for k in range(41)])
    d.line([a, b], fill=e, width=w + 2); d.line([a, b], fill=c, width=w)
    t = math.atan2(b[1] - a[1], b[0] - a[0]); n = 5 * w
    d.polygon([b] + [(b[0] - n * math.cos(t + s), b[1] - n * math.sin(t + s)) for s in (.42, -.42)], fill=c, outline=e)

def label(d, x, y, text, f, W, H):
    x1, y1, x2, y2 = d.multiline_textbbox((0, 0), text, font=f, align='center'); w, h = x2 - x1, y2 - y1; p = f.size * .4
    x = min(max(x, w / 2 + p + 3), W - w / 2 - p - 3); y = min(max(y, h / 2 + p + 3), H - h / 2 - p - 3)
    d.rectangle([int(v) for v in (x - w / 2 - p, y - h / 2 - p, x + w / 2 + p, y + h / 2 + p)], fill=FILL, outline=EDGE, width=2)
    d.multiline_text((x - w / 2 - x1, y - h / 2 - y1), text, font=f, fill=INK, align='center')

def draw(name, items, out):
    im = Image.open(os.path.join(HERE, 'raw', name + '.png')).convert('RGB'); W, H = im.size; d = ImageDraw.Draw(im); f = font(max(15, int(W * .0165))); w = max(2, W // 500)
    for i in items:
        if i[0] == 'v':
            c, e = colours(im, [(i[1] + 4, y) for y in range(i[2], i[3], 8)])
            for y in range(i[2], i[3], 10): d.line([(i[1], y), (i[1], min(y + 6, i[3]))], fill=c, width=2)
        if i[0] == 'b': d.rectangle((i[1] - 2, i[2] - 2, i[3] + 2, i[4] + 2), outline=FILL, width=w + 5); d.rectangle(i[1:5], outline=EDGE, width=w + 1)
        if i[0] == 'h':
            m = (i[1] + i[2]) / 2.; arrow(im, d, (m, i[3]), (i[1], i[3]), w); arrow(im, d, (m, i[3]), (i[2], i[3]), w)
        if i[0] == 'n':
            for t in i[4:]: arrow(im, d, (i[1], i[2]), t, w)
    for i in items:
        if i[0] == 'n': label(d, i[1], i[2], i[3], f, W, H)
        if i[0] == 'h': label(d, (i[1] + i[2]) / 2., i[3] + f.size * 1.5, i[4], f, W, H)
    im.quantize(200, dither=Image.Dither.NONE).save(out, optimize=True)

n = 0
for name, items in A.items():
    if len(sys.argv) > 1 and sys.argv[1] not in name: continue
    folder = glob.glob(os.path.join(HERE, '..', PART[name[:2]] + '_*'))[0]; draw(name, items, os.path.join(folder, 'images', name[3:] + '.png')); n += 1
print('%d screenshots' % n)
