#!/usr/bin/env python3
"""Generates all icon / splash graphics (SVG, PNG, Android vector XML) and the Dart logo shapes
from ONE geometry definition (108x108 adaptive-icon grid). Run: python3 tool/make_icons.py"""
import math, os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RES = os.path.join(ROOT, 'android_overlay', 'app', 'src', 'main', 'res')
DESIGN = os.path.join(ROOT, 'design')
for d in (RES, DESIGN):
    os.makedirs(d, exist_ok=True)

PURPLE, PURPLE2, YELLOW, GREEN = '#7566D9', '#5B4BC4', '#F3B94F', '#59B99C'

def star_cmds(cx=54, cy=30, R=8.2, r=3.6):
    pts = []
    for i in range(10):
        ang = math.radians(-90 + i * 36)
        rad = R if i % 2 == 0 else r
        pts.append((cx + rad * math.cos(ang), cy + rad * math.sin(ang)))
    c = [('M',) + pts[0]] + [('L',) + p for p in pts[1:]] + [('Z',)]
    return c

SHAPES = {
 'leftPage':  [('M',53,70),('C',46,64,38,62,30,64),('L',30,42),('C',38,40,46,42,53,48),('Z',)],
 'rightPage': [('M',55,70),('C',62,64,70,62,78,64),('L',78,42),('C',70,40,62,42,55,48),('Z',)],
 'edge':      [('M',30,68),('C',38,66,47,68,53,74),('L',55,74),('C',61,68,70,66,78,68),('L',78,71),
               ('C',70,69,61,71,55,77),('L',53,77),('C',47,71,38,69,30,71),('Z',)],
 'star':      star_cmds(),
}

def fmt(v): return ('%.2f' % v).rstrip('0').rstrip('.')
def d_string(cmds):
    out = []
    for c in cmds:
        if c[0] == 'Z': out.append('Z')
        else: out.append(c[0] + ' '.join(fmt(v) for v in c[1:]))
    return ' '.join(out)

def sample(cmds):
    pts, cur = [], (0, 0)
    for c in cmds:
        if c[0] == 'M': cur = (c[1], c[2]); pts.append(cur)
        elif c[0] == 'L': cur = (c[1], c[2]); pts.append(cur)
        elif c[0] == 'C':
            x0, y0 = cur
            for i in range(1, 21):
                t = i / 20; u = 1 - t
                x = u**3*x0 + 3*u*u*t*c[1] + 3*u*t*t*c[3] + t**3*c[5]
                y = u**3*y0 + 3*u*u*t*c[2] + 3*u*t*t*c[4] + t**3*c[6]
                pts.append((x, y))
            cur = (c[5], c[6])
    return pts

def hexrgb(h): h = h.lstrip('#'); return tuple(int(h[i:i+2], 16) for i in (0, 2, 4))

def render_fg(size, scale=1.0, colors=None, mono=False, ss=4):
    """RGBA layer of the logo on a 108-unit grid, scaled about center."""
    colors = colors or {'leftPage': '#FFFFFF', 'rightPage': '#E6E2FF', 'edge': GREEN, 'star': YELLOW}
    S = size * ss
    img = Image.new('RGBA', (S, S), (0, 0, 0, 0)); dr = ImageDraw.Draw(img)
    k = S / 108.0
    def tr(p): return ((54 + (p[0]-54)*scale) * k, (54 + (p[1]-54)*scale) * k)
    for name in ('edge', 'leftPage', 'rightPage', 'star'):
        col = (255, 255, 255, 255) if mono else hexrgb(colors[name]) + (255,)
        dr.polygon([tr(p) for p in sample(SHAPES[name])], fill=col)
    return img.resize((size, size), Image.LANCZOS)

def render_bg(size, rounded=False):
    img = Image.new('RGBA', (size, size)); px = img.load()
    c1, c2 = hexrgb(PURPLE), hexrgb(PURPLE2)
    for y in range(size):
        for x in range(size):
            t = (x + y) / (2.0 * size)
            px[x, y] = tuple(int(c1[i] + (c2[i]-c1[i]) * t) for i in range(3)) + (255,)
    if rounded:
        m = Image.new('L', (size*4, size*4), 0)
        ImageDraw.Draw(m).rounded_rectangle([0, 0, size*4-1, size*4-1], radius=int(size*4*0.22), fill=255)
        img.putalpha(m.resize((size, size), Image.LANCZOS))
    return img

# ---------- PNG exports ----------
master = render_bg(1024, rounded=True)
master.alpha_composite(render_fg(1024, scale=1.5))
master.save(os.path.join(DESIGN, 'app_icon_1024.png'))
render_fg(1024).save(os.path.join(DESIGN, 'adaptive_foreground_1024.png'))
render_bg(1024).save(os.path.join(DESIGN, 'adaptive_background_1024.png'))

dens = {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}
for n, f in dens.items():
    d = os.path.join(RES, 'mipmap-' + n); os.makedirs(d, exist_ok=True)
    legacy = int(48 * f)
    lg = render_bg(legacy * 2, rounded=True); lg.alpha_composite(render_fg(legacy * 2, scale=1.5))
    lg.resize((legacy, legacy), Image.LANCZOS).save(os.path.join(d, 'ic_launcher.png'))
    lg.resize((legacy, legacy), Image.LANCZOS).save(os.path.join(d, 'ic_launcher_round.png'))
    big = int(108 * f)
    render_fg(big).save(os.path.join(d, 'ic_launcher_foreground.png'))
    render_bg(big).save(os.path.join(d, 'ic_launcher_background.png'))
    render_fg(big, mono=True).save(os.path.join(d, 'ic_launcher_monochrome.png'))

os.makedirs(os.path.join(RES, 'mipmap-anydpi-v26'), exist_ok=True)
open(os.path.join(RES, 'mipmap-anydpi-v26', 'ic_launcher.xml'), 'w').write('''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome"/>
</adaptive-icon>
''')
open(os.path.join(RES, 'mipmap-anydpi-v26', 'ic_launcher_round.xml'), 'w').write(open(os.path.join(RES, 'mipmap-anydpi-v26', 'ic_launcher.xml')).read())

# ---------- SVG ----------
def svg_paths(colors):
    return ''.join('<path d="%s" fill="%s"/>' % (d_string(SHAPES[n]), colors[n]) for n in ('edge', 'leftPage', 'rightPage', 'star'))
W = {'leftPage': '#FFFFFF', 'rightPage': '#E6E2FF', 'edge': GREEN, 'star': YELLOW}
defs = '<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient></defs>' % (PURPLE, PURPLE2)
open(os.path.join(DESIGN, 'app_icon.svg'), 'w').write(
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 108 108" width="1024" height="1024">%s<rect width="108" height="108" rx="24" fill="url(#g)"/><g transform="translate(54 54) scale(1.5) translate(-54 -54)">%s</g></svg>' % (defs, svg_paths(W)))
open(os.path.join(DESIGN, 'adaptive_foreground.svg'), 'w').write('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 108 108">%s</svg>' % svg_paths(W))
open(os.path.join(DESIGN, 'adaptive_background.svg'), 'w').write('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 108 108">%s<rect width="108" height="108" fill="url(#g)"/></svg>' % defs)

# ---------- Android vector drawables (splash + notification) ----------
def vector(colors, name, scale=1.0):
    paths = ''.join('    <path android:fillColor="%s" android:pathData="%s"/>\n' % (colors[n], d_string(SHAPES[n])) for n in ('edge', 'leftPage', 'rightPage', 'star'))
    s = ('<?xml version="1.0" encoding="utf-8"?>\n<vector xmlns:android="http://schemas.android.com/apk/res/android"\n'
         '    android:width="108dp" android:height="108dp" android:viewportWidth="108" android:viewportHeight="108">\n'
         '  <group android:pivotX="54" android:pivotY="54" android:scaleX="%s" android:scaleY="%s">\n%s  </group>\n</vector>\n') % (scale, scale, paths)
    for folder in (name[0],):
        d = os.path.join(RES, folder); os.makedirs(d, exist_ok=True)
        open(os.path.join(d, name[1]), 'w').write(s)
LIGHT = {'leftPage': PURPLE, 'rightPage': '#9A8EEA', 'edge': GREEN, 'star': YELLOW}
DARK = {'leftPage': '#EDEAFF', 'rightPage': '#C9C2FF', 'edge': GREEN, 'star': YELLOW}
vector(LIGHT, ('drawable', 'splash_logo.xml'), 1.0)
vector(DARK, ('drawable-night', 'splash_logo.xml'), 1.0)
vector(LIGHT, ('drawable', 'splash_icon.xml'), 1.0)
vector(DARK, ('drawable-night', 'splash_icon.xml'), 1.0)
vector({n: '#FFFFFF' for n in W}, ('drawable', 'ic_stat_notify.xml'), 1.3)

# ---------- Dart logo shapes ----------
def dart_path(cmds):
    out = ['    final p = Path();']
    for c in cmds:
        if c[0] == 'M': out.append('    p.moveTo(%s, %s);' % (fmt(c[1]), fmt(c[2])))
        elif c[0] == 'L': out.append('    p.lineTo(%s, %s);' % (fmt(c[1]), fmt(c[2])))
        elif c[0] == 'C': out.append('    p.cubicTo(%s);' % ', '.join(fmt(v) for v in c[1:]))
        else: out.append('    p.close();')
    out.append('    return p;')
    return '\n'.join(out)
dart = ['// GENERATED by tool/make_icons.py - do not edit by hand.', "import 'dart:ui';", '', 'class LogoShapes {']
for n in ('leftPage', 'rightPage', 'edge', 'star'):
    dart.append('  static Path %s() {\n%s\n  }\n' % (n, dart_path(SHAPES[n])))
dart.append('}')
open(os.path.join(ROOT, 'lib', 'core', 'widgets', 'logo_shapes.dart'), 'w').write('\n'.join(dart) + '\n')

# ---------- splash/launch colors & styles ----------
def w(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True); open(path, 'w').write(text)
w(RES + '/values/colors.xml', '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n    <color name="splash_bg">#F6F4FF</color>\n</resources>\n')
w(RES + '/values-night/colors.xml', '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n    <color name="splash_bg">#171624</color>\n</resources>\n')
for folder in ('drawable', 'drawable-night'):
    w(RES + '/%s/launch_background.xml' % folder, '''<?xml version="1.0" encoding="utf-8"?>
<layer-list xmlns:android="http://schemas.android.com/apk/res/android">
    <item android:drawable="@color/splash_bg"/>
    <item>
        <bitmap android:gravity="center" android:src="@drawable/splash_logo"/>
    </item>
</layer-list>
''')
w(RES + '/values/styles.xml', '''<?xml version="1.0" encoding="utf-8"?>
<resources>
    <style name="LaunchTheme" parent="@android:style/Theme.Light.NoTitleBar">
        <item name="android:windowBackground">@drawable/launch_background</item>
        <item name="android:forceDarkAllowed">false</item>
        <item name="android:windowDrawsSystemBarBackgrounds">false</item>
    </style>
    <style name="NormalTheme" parent="@android:style/Theme.Light.NoTitleBar">
        <item name="android:windowBackground">?android:colorBackground</item>
    </style>
</resources>
''')
w(RES + '/values-night/styles.xml', '''<?xml version="1.0" encoding="utf-8"?>
<resources>
    <style name="LaunchTheme" parent="@android:style/Theme.Black.NoTitleBar">
        <item name="android:windowBackground">@drawable/launch_background</item>
        <item name="android:windowDrawsSystemBarBackgrounds">false</item>
    </style>
    <style name="NormalTheme" parent="@android:style/Theme.Black.NoTitleBar">
        <item name="android:windowBackground">?android:colorBackground</item>
    </style>
</resources>
''')
for folder, parent in (('values-v31', 'Theme.Light.NoTitleBar'), ('values-night-v31', 'Theme.Black.NoTitleBar')):
    w(RES + '/%s/styles.xml' % folder, '''<?xml version="1.0" encoding="utf-8"?>
<resources>
    <style name="LaunchTheme" parent="@android:style/%s">
        <item name="android:windowSplashScreenBackground">@color/splash_bg</item>
        <item name="android:windowSplashScreenAnimatedIcon">@drawable/splash_icon</item>
        <item name="android:windowDrawsSystemBarBackgrounds">false</item>
    </style>
    <style name="NormalTheme" parent="@android:style/%s">
        <item name="android:windowBackground">?android:colorBackground</item>
    </style>
</resources>
''' % (parent, parent))
print('icons ok')
