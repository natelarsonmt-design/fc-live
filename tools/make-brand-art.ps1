# Generates the tvOS app icon layers and top shelf images for Homestand Live
# into Sources/Assets.xcassets. Windows PowerShell 5.1 + System.Drawing.
#   powershell -ExecutionPolicy Bypass -File tools/make-brand-art.ps1
param([string]$Root = (Split-Path -Parent $PSScriptRoot))

Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Drawing.Text;
using System.Runtime.InteropServices;

public static class BrandArt {
    static Color Navy = ColorTranslator.FromHtml("#0B1220");
    static Color NavyTop = ColorTranslator.FromHtml("#1C2F55");
    static Color Gold = ColorTranslator.FromHtml("#F2B01E");
    static Color GoldLight = ColorTranslator.FromHtml("#FFC94A");
    static Color Live = ColorTranslator.FromHtml("#E5484D");

    static Bitmap Canvas(int w, int h, out Graphics g) {
        var bmp = new Bitmap(w, h, PixelFormat.Format32bppArgb);
        g = Graphics.FromImage(bmp);
        g.SmoothingMode = SmoothingMode.AntiAlias;
        g.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;
        g.InterpolationMode = InterpolationMode.HighQualityBicubic;
        g.Clear(Color.Transparent);
        return bmp;
    }

    static void Background(Graphics g, int w, int h) {
        using (var b = new LinearGradientBrush(new Rectangle(0, 0, w, h), NavyTop, Navy, 90f))
            g.FillRectangle(b, 0, 0, w, h);
        // soft gold glow, upper right
        using (var path = new GraphicsPath()) {
            path.AddEllipse(w * 0.45f, -h * 0.6f, w * 0.9f, h * 1.4f);
            using (var pb = new PathGradientBrush(path)) {
                pb.CenterColor = Color.FromArgb(70, Gold);
                pb.SurroundColors = new[] { Color.FromArgb(0, Gold) };
                g.FillPath(pb, path);
            }
        }
        // stadium-light stripes
        using (var pen = new Pen(Color.FromArgb(14, Color.White), Math.Max(2, h / 40f)))
            for (int i = -2; i < 8; i++)
                g.DrawLine(pen, w * (0.1f * i), h, w * (0.1f * i + 0.35f), 0);
    }

    static PointF[] Plate(float cx, float cy, float s) {
        float x = cx - s / 2, y = cy - s / 2;
        return new[] {
            new PointF(x, y), new PointF(x + s, y), new PointF(x + s, y + s * 0.5f),
            new PointF(cx, y + s), new PointF(x, y + s * 0.5f)
        };
    }

    static void DrawPlate(Graphics g, float cx, float cy, float s) {
        var pts = Plate(cx, cy, s);
        // drop shadow
        using (var sh = new SolidBrush(Color.FromArgb(90, 0, 0, 0))) {
            var shadow = Plate(cx + s * 0.03f, cy + s * 0.05f, s);
            g.FillPolygon(sh, shadow);
        }
        using (var b = new LinearGradientBrush(new RectangleF(cx - s / 2, cy - s / 2, s, s), GoldLight, Gold, 90f))
            g.FillPolygon(b, pts);
        using (var pen = new Pen(Color.FromArgb(235, Color.White), Math.Max(2, s * 0.045f)) { LineJoin = LineJoin.Round })
            g.DrawPolygon(pen, pts);
    }

    /// Navy play button in the lower point of the plate, under the stamp.
    static void DrawPlay(Graphics g, float cx, float cy, float s) {
        float w = s * 0.20f, h = s * 0.23f;
        float x = cx - w / 2 + s * 0.02f, y = cy - h / 2 + s * 0.19f;
        using (var b = new SolidBrush(Navy))
            g.FillPolygon(b, new[] { new PointF(x, y), new PointF(x + w, y + h / 2), new PointF(x, y + h) });
    }

    // ---- Rubber stamp: "LIVE" in a double-ruled box, tilted, running out of ink ----
    static Color Ink = ColorTranslator.FromHtml("#D42A3A");

    static float Hash(int x, int y, int seed) {
        unchecked {
            uint h = (uint)(x * 374761393 + y * 668265263 + seed * 144665);
            h = (h ^ (h >> 13)) * 1274126177u;
            h ^= h >> 16;
            return (h & 0xFFFFFF) / (float)0xFFFFFF;
        }
    }
    static float Ease(float t) { return t * t * (3 - 2 * t); }
    static float SmoothStep(float e0, float e1, float x) { return Ease(Math.Max(0f, Math.Min(1f, (x - e0) / (e1 - e0)))); }
    static float Noise(float x, float y, int seed) {
        int ix = (int)Math.Floor(x), iy = (int)Math.Floor(y);
        float fx = Ease(x - ix), fy = Ease(y - iy);
        float a = Hash(ix, iy, seed), b = Hash(ix + 1, iy, seed), c = Hash(ix, iy + 1, seed), d = Hash(ix + 1, iy + 1, seed);
        return a + (b - a) * fx + (c - a) * fy + (a - b - c + d) * fx * fy;
    }

    /// Draws the stamp centered at (cx, cy), w wide, rotated by angle degrees.
    /// The border and the lettering are inked separately: the border is
    /// complete all the way around with small random gaps; the lettering
    /// gets lighter toward the lower right, as if the pad was running dry.
    static void DrawStamp(Graphics target, int cw, int ch, float cx, float cy, float w, float angle, PointF[] paper) {
        float h = w * 0.36f;
        int[] mask = PaperMask(cw, ch, paper);
        using (var border = StampLayer(cw, ch, cx, cy, angle))
        using (var letters = StampLayer(cw, ch, cx, cy, angle)) {
            using (var g = Prep(border, cx, cy, angle)) {
                var outer = new RectangleF(-w / 2, -h / 2, w, h);
                using (var path = Rounded(outer, h * 0.10f))
                using (var pen = new Pen(Ink, h * 0.09f) { LineJoin = LineJoin.Round }) g.DrawPath(pen, path);
                var inner = RectangleF.Inflate(outer, -h * 0.15f, -h * 0.15f);
                using (var path = Rounded(inner, h * 0.05f))
                using (var pen = new Pen(Ink, h * 0.035f)) g.DrawPath(pen, path);
            }
            using (var g = Prep(letters, cx, cy, angle))
            using (var f = new Font("Segoe UI Black", h * 0.80f, FontStyle.Regular, GraphicsUnit.Pixel))
            using (var b = new SolidBrush(Ink)) {
                var fmt = new StringFormat { Alignment = StringAlignment.Center, LineAlignment = StringAlignment.Center };
                g.DrawString("LIVE", f, b, new RectangleF(-w / 2, -h / 2 + h * 0.03f, w, h), fmt);
            }
            Distress(border, cx, cy, w, h, angle, mask, true);
            Distress(letters, cx, cy, w, h, angle, mask, false);
            target.DrawImage(border, 0, 0, cw, ch);
            target.DrawImage(letters, 0, 0, cw, ch);
        }
    }

    static Bitmap StampLayer(int cw, int ch, float cx, float cy, float angle) {
        return new Bitmap(cw, ch, PixelFormat.Format32bppArgb);
    }

    static Graphics Prep(Bitmap bmp, float cx, float cy, float angle) {
        var g = Graphics.FromImage(bmp);
        g.SmoothingMode = SmoothingMode.AntiAlias;
        g.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;
        g.TranslateTransform(cx, cy);
        g.RotateTransform(angle);
        return g;
    }

    /// Anti-aliased plate silhouette: ink only lands on the plate.
    static int[] PaperMask(int cw, int ch, PointF[] paper) {
        using (var m = new Bitmap(cw, ch, PixelFormat.Format32bppArgb)) {
            using (var mg = Graphics.FromImage(m)) {
                mg.SmoothingMode = SmoothingMode.AntiAlias;
                using (var wb = new SolidBrush(Color.White)) mg.FillPolygon(wb, paper);
            }
            var md = m.LockBits(new Rectangle(0, 0, cw, ch), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
            var mask = new int[md.Stride / 4 * ch];
            Marshal.Copy(md.Scan0, mask, 0, mask.Length);
            m.UnlockBits(md);
            return mask;
        }
    }

    /// Knocks ink out of a stamp layer.
    ///  border: small, scattered gaps and grain; no region is lost entirely.
    ///  letters: grain and blotches that thicken toward the lower right.
    static void Distress(Bitmap bmp, float cx, float cy, float w, float h, float angle, int[] mask, bool border) {
        var data = bmp.LockBits(new Rectangle(0, 0, bmp.Width, bmp.Height), ImageLockMode.ReadWrite, PixelFormat.Format32bppArgb);
        int stride = data.Stride / 4, n = stride * bmp.Height;
        var px = new int[n];
        Marshal.Copy(data.Scan0, px, 0, n);
        double rad = angle * Math.PI / 180;
        float cos = (float)Math.Cos(rad), sin = (float)Math.Sin(rad);
        for (int y = 0; y < bmp.Height; y++) {
            for (int x = 0; x < bmp.Width; x++) {
                int i = y * stride + x;
                uint p = (uint)px[i];
                uint a = p >> 24;
                if (a == 0) continue;
                uint paperA = (uint)mask[i] >> 24;
                if (paperA == 0) { px[i] = 0; continue; }
                float dx = x - cx, dy = y - cy;
                float u = dx * cos + dy * sin, v = -dx * sin + dy * cos;   // stamp-local
                float su = u / h, sv = v / h;
                float grain = Noise(su * 30f, sv * 30f, 23);
                float keep;
                if (border) {
                    float gaps = Noise(su * 4.5f + 3, sv * 4.5f + 3, 31) * 0.65f + Noise(su * 12f, sv * 12f, 37) * 0.35f;
                    float ink = 0.50f + (gaps - 0.5f) * 1.3f + (grain - 0.5f) * 0.4f;
                    keep = SmoothStep(0.30f, 0.42f, ink);
                } else {
                    float diag = ((u + w / 2) + (v + h / 2)) / (w + h);    // 0 top-left .. 1 bottom-right
                    float fade = 1f - 0.5f * SmoothStep(0.30f, 1.0f, diag);
                    float blot = Noise(su * 2.4f + 9, sv * 2.4f + 9, 7) * 0.6f + Noise(su * 7f, sv * 7f, 11) * 0.4f;
                    float ink = fade * 1.1f + (blot - 0.5f) * 0.8f + (grain - 0.5f) * 0.45f;
                    keep = SmoothStep(0.28f, 0.50f, ink);
                }
                uint na = (uint)(a * keep * paperA / 255f);
                px[i] = (int)((na << 24) | (p & 0x00FFFFFF));
            }
        }
        Marshal.Copy(px, 0, data.Scan0, n);
        bmp.UnlockBits(data);
    }

    /// The LIVE stamp as it sits on the home plate mark: as big as it can be
    /// while the whole tilted box still lands inside the plate.
    static void DrawStampOnPlate(Graphics g, int cw, int ch, float cx, float cy, float s) {
        DrawStamp(g, cw, ch, cx, cy - s * 0.15f, s * 0.80f, -14f, Plate(cx, cy, s));
    }

    static void DrawLivePill(Graphics g, float x, float y, float height) {
        using (var f = new Font("Segoe UI Black", height * 0.55f, FontStyle.Regular, GraphicsUnit.Pixel)) {
            var size = g.MeasureString("LIVE", f);
            float w = size.Width + height * 0.4f;
            var rect = new RectangleF(x, y, w, height);
            using (var path = Rounded(rect, height * 0.22f))
            using (var b = new SolidBrush(Live)) g.FillPath(b, path);
            using (var tb = new SolidBrush(Color.White)) {
                var fmt = new StringFormat { Alignment = StringAlignment.Center, LineAlignment = StringAlignment.Center };
                g.DrawString("LIVE", f, tb, rect, fmt);
            }
        }
    }

    /// Saves with no alpha channel at all (tvOS requires opaque back layers
    /// and top shelf images; anti-aliased edges would leave partial alpha).
    static void SaveOpaque(Bitmap bmp, string file) {
        using (var flat = new Bitmap(bmp.Width, bmp.Height, PixelFormat.Format24bppRgb))
        using (var g = Graphics.FromImage(flat)) {
            g.Clear(Navy);
            g.DrawImage(bmp, 0, 0, bmp.Width, bmp.Height);
            g.Dispose();
            flat.Save(file, ImageFormat.Png);
        }
    }

    static GraphicsPath Rounded(RectangleF r, float rad) {
        var p = new GraphicsPath(); float d = rad * 2;
        p.AddArc(r.X, r.Y, d, d, 180, 90); p.AddArc(r.Right - d, r.Y, d, d, 270, 90);
        p.AddArc(r.Right - d, r.Bottom - d, d, d, 0, 90); p.AddArc(r.X, r.Bottom - d, d, d, 90, 90);
        p.CloseFigure(); return p;
    }

    // ---- App icon layers (400x240-shaped canvases at any scale) ----
    public static void IconBack(string file, int w, int h) {
        Graphics g; using (var bmp = Canvas(w, h, out g)) { g.Clear(Navy); Background(g, w, h); g.Dispose(); SaveOpaque(bmp, file); }
    }
    public static void IconMiddle(string file, int w, int h) {
        Graphics g; using (var bmp = Canvas(w, h, out g)) {
            float s = h * 0.62f, cx = w / 2f, cy = h * 0.47f;
            DrawPlate(g, cx, cy, s);
            DrawPlay(g, cx, cy, s);
            g.Dispose(); bmp.Save(file, ImageFormat.Png);
        }
    }
    public static void IconFront(string file, int w, int h) {
        Graphics g; using (var bmp = Canvas(w, h, out g)) {
            float s = h * 0.62f;
            DrawStampOnPlate(g, w, h, w / 2f, h * 0.47f, s);
            g.Dispose(); bmp.Save(file, ImageFormat.Png);
        }
    }

    // ---- The mark alone, transparent, for in-app use (Image("BrandMark")) ----
    public static void Mark(string file, int n) {
        Graphics g; using (var bmp = Canvas(n, n, out g)) {
            float s = n * 0.86f, cx = n / 2f - n * 0.012f, cy = n / 2f - n * 0.02f;
            DrawPlate(g, cx, cy, s);
            DrawPlay(g, cx, cy, s);
            DrawStampOnPlate(g, n, n, cx, cy, s);
            g.Dispose(); bmp.Save(file, ImageFormat.Png);
        }
    }

    // ---- iPhone / iPad app icon: the mark on the navy wash, square, opaque ----
    public static void PhoneIcon(string file, int n) {
        Graphics g; using (var bmp = Canvas(n, n, out g)) {
            g.Clear(Navy);
            Background(g, n, n);
            float s = n * 0.70f, cx = n / 2f - n * 0.01f, cy = n / 2f - n * 0.015f;
            DrawPlate(g, cx, cy, s);
            DrawPlay(g, cx, cy, s);
            DrawStampOnPlate(g, n, n, cx, cy, s);
            g.Dispose(); SaveOpaque(bmp, file);
        }
    }

    // ---- Android adaptive icon: foreground (mark only, transparent) ----
    // The launcher masks the 108dp layer to roughly its middle 72dp, so the
    // mark is sized to sit inside the 66dp safe zone like the iPhone icon.
    public static void AndroidForeground(string file, int n) {
        Graphics g; using (var bmp = Canvas(n, n, out g)) {
            float s = n * 0.45f, cx = n / 2f - n * 0.006f, cy = n / 2f - n * 0.01f;
            DrawPlate(g, cx, cy, s);
            DrawPlay(g, cx, cy, s);
            DrawStampOnPlate(g, n, n, cx, cy, s);
            g.Dispose(); bmp.Save(file, ImageFormat.Png);
        }
    }

    // ---- Android adaptive icon: background (the navy wash, opaque) ----
    public static void AndroidBackground(string file, int n) {
        Graphics g; using (var bmp = Canvas(n, n, out g)) { g.Clear(Navy); Background(g, n, n); g.Dispose(); SaveOpaque(bmp, file); }
    }

    // ---- Top shelf banner ----
    public static void TopShelf(string file, int w, int h) {
        Graphics g; using (var bmp = Canvas(w, h, out g)) {
            g.Clear(Navy);
            Background(g, w, h);
            float s = h * 0.46f, cx = w * 0.5f - h * 0.95f, cy = h * 0.48f;
            DrawPlate(g, cx, cy, s);
            DrawPlay(g, cx, cy, s);
            DrawStampOnPlate(g, w, h, cx, cy, s);
            float tx = cx + s * 0.75f;
            // Wordmark "HomestandLIVE": white Homestand, stamp-red LIVE.
            using (var f = new Font("Segoe UI Black", h * 0.21f, FontStyle.Regular, GraphicsUnit.Pixel))
            using (var b = new SolidBrush(Color.White))
            using (var r = new SolidBrush(Ink))
            using (var fmt = (StringFormat)StringFormat.GenericTypographic.Clone()) {
                fmt.FormatFlags |= StringFormatFlags.MeasureTrailingSpaces;
                float ty = cy - h * 0.25f + h * 0.035f;
                g.DrawString("Homestand", f, b, tx + h * 0.012f, ty, fmt);
                float lead = g.MeasureString("Homestand", f, PointF.Empty, fmt).Width;
                g.DrawString("LIVE", f, r, tx + h * 0.012f + lead, ty, fmt);
            }
            using (var f2 = new Font("Segoe UI Semibold", h * 0.055f, FontStyle.Regular, GraphicsUnit.Pixel))
            using (var b2 = new SolidBrush(Color.FromArgb(190, Color.White)))
                g.DrawString("SMALL-COLLEGE SPORTS, WHEREVER YOU WATCH", f2, b2, tx + h * 0.012f, cy + h * 0.02f);
            g.Dispose(); SaveOpaque(bmp, file);
        }
    }
}
'@

$cat = Join-Path $Root "Sources/Assets.xcassets"
$brand = Join-Path $cat "App Icon & Top Shelf Image.brandassets"
$info = '"info" : { "author" : "xcode", "version" : 1 }'

function Write-Json($path, $text) {
    New-Item -ItemType Directory -Force (Split-Path $path) | Out-Null
    [IO.File]::WriteAllText($path, $text, (New-Object Text.UTF8Encoding($false)))
}

# Clear old art first: the collection Contents.json below must survive.
if (Test-Path $brand) { Remove-Item -Recurse -Force $brand }
Write-Json "$cat/Contents.json" "{ $info }"
Write-Json "$brand/Contents.json" @"
{
  "assets" : [
    { "filename" : "App Icon - App Store.imagestack", "idiom" : "tv", "role" : "primary-app-icon", "size" : "1280x768" },
    { "filename" : "App Icon.imagestack", "idiom" : "tv", "role" : "primary-app-icon", "size" : "400x240" },
    { "filename" : "Top Shelf Image Wide.imageset", "idiom" : "tv", "role" : "top-shelf-image-wide", "size" : "2320x720" },
    { "filename" : "Top Shelf Image.imageset", "idiom" : "tv", "role" : "top-shelf-image", "size" : "1920x720" }
  ],
  $info
}
"@

function Make-Stack($name, $w, $h, [int[]]$scales) {
    $stack = "$brand/$name.imagestack"
    Write-Json "$stack/Contents.json" @"
{
  "layers" : [ { "filename" : "Front.imagestacklayer" }, { "filename" : "Middle.imagestacklayer" }, { "filename" : "Back.imagestacklayer" } ],
  $info
}
"@
    foreach ($layer in "Front", "Middle", "Back") {
        $set = "$stack/$layer.imagestacklayer/Content.imageset"
        Write-Json "$stack/$layer.imagestacklayer/Contents.json" "{ $info }"
        $images = @()
        foreach ($s in $scales) {
            $file = "$($layer.ToLower())@$($s)x.png"
            $images += "{ `"filename`" : `"$file`", `"idiom`" : `"tv`", `"scale`" : `"$($s)x`" }"
            $path = Join-Path $set $file
            New-Item -ItemType Directory -Force $set | Out-Null
            switch ($layer) {
                "Back"   { [BrandArt]::IconBack($path, $w * $s, $h * $s) }
                "Middle" { [BrandArt]::IconMiddle($path, $w * $s, $h * $s) }
                "Front"  { [BrandArt]::IconFront($path, $w * $s, $h * $s) }
            }
        }
        Write-Json "$set/Contents.json" "{ `"images`" : [ $($images -join ', ') ], $info }"
    }
}

function Make-Shelf($name, $w, $h) {
    $set = "$brand/$name.imageset"
    New-Item -ItemType Directory -Force $set | Out-Null
    [BrandArt]::TopShelf((Join-Path $set "shelf@1x.png"), $w, $h)
    [BrandArt]::TopShelf((Join-Path $set "shelf@2x.png"), $w * 2, $h * 2)
    Write-Json "$set/Contents.json" "{ `"images`" : [ { `"filename`" : `"shelf@1x.png`", `"idiom`" : `"tv`", `"scale`" : `"1x`" }, { `"filename`" : `"shelf@2x.png`", `"idiom`" : `"tv`", `"scale`" : `"2x`" } ], $info }"
}

Make-Stack "App Icon" 400 240 @(1, 2)
Make-Stack "App Icon - App Store" 1280 768 @(1)
Make-Shelf "Top Shelf Image" 1920 720
Make-Shelf "Top Shelf Image Wide" 2320 720
$mark = "$cat/BrandMark.imageset"
New-Item -ItemType Directory -Force $mark | Out-Null
[BrandArt]::Mark((Join-Path $mark "mark@1x.png"), 256)
[BrandArt]::Mark((Join-Path $mark "mark@2x.png"), 512)
Write-Json "$mark/Contents.json" "{ `"images`" : [ { `"filename`" : `"mark@1x.png`", `"idiom`" : `"tv`", `"scale`" : `"1x`" }, { `"filename`" : `"mark@2x.png`", `"idiom`" : `"tv`", `"scale`" : `"2x`" } ], $info }"

# iPhone & iPad app (iOS/Assets.xcassets): app icon + the same mark.
$ios = Join-Path $Root "iOS/Assets.xcassets"
New-Item -ItemType Directory -Force $ios | Out-Null
Write-Json "$ios/Contents.json" "{ $info }"
$icon = "$ios/AppIcon.appiconset"
New-Item -ItemType Directory -Force $icon | Out-Null
[BrandArt]::PhoneIcon((Join-Path $icon "icon-1024.png"), 1024)
Write-Json "$icon/Contents.json" "{ `"images`" : [ { `"filename`" : `"icon-1024.png`", `"idiom`" : `"universal`", `"platform`" : `"ios`", `"size`" : `"1024x1024`" } ], $info }"
$iosMark = "$ios/BrandMark.imageset"
New-Item -ItemType Directory -Force $iosMark | Out-Null
[BrandArt]::Mark((Join-Path $iosMark "mark@2x.png"), 512)
[BrandArt]::Mark((Join-Path $iosMark "mark@3x.png"), 768)
Write-Json "$iosMark/Contents.json" "{ `"images`" : [ { `"filename`" : `"mark@2x.png`", `"idiom`" : `"universal`", `"scale`" : `"2x`" }, { `"filename`" : `"mark@3x.png`", `"idiom`" : `"universal`", `"scale`" : `"3x`" } ], $info }"

# Android & Google TV app (android/app/src/main/res): adaptive icon layers,
# the in-app mark, and the 512 px Play Store icon (kept out of the APK).
$res = Join-Path $Root "android/app/src/main/res"
$densities = @{ "mdpi" = 1; "hdpi" = 1.5; "xhdpi" = 2; "xxhdpi" = 3; "xxxhdpi" = 4 }
foreach ($d in $densities.Keys) {
    $dir = "$res/mipmap-$d"
    New-Item -ItemType Directory -Force $dir | Out-Null
    $px = [int](108 * $densities[$d])
    [BrandArt]::AndroidForeground((Join-Path $dir "ic_launcher_foreground.png"), $px)
    [BrandArt]::AndroidBackground((Join-Path $dir "ic_launcher_background.png"), $px)
}
New-Item -ItemType Directory -Force "$res/drawable-nodpi" | Out-Null
[BrandArt]::Mark((Join-Path "$res/drawable-nodpi" "brand_mark.png"), 512)
$play = Join-Path $Root "android/store"
New-Item -ItemType Directory -Force $play | Out-Null
[BrandArt]::PhoneIcon((Join-Path $play "play-icon-512.png"), 512)
Write-Output "Brand art written to $cat, $ios and $res"
