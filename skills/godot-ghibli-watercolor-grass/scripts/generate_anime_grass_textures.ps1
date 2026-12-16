<#
.SYNOPSIS
    Procedural Studio Ghibli / Anime Watercolor Grass Texture Suite Generator (Zero external dependencies, Windows PowerShell + System.Drawing).
.DESCRIPTION
    Generates three ready-to-import PNG textures for Godot 4.x Mobile stylized meadows:
      1. tex_anime_grass_cards.png         (512x512, 2x2 atlas of pure-white curved gouache grass blades, bleed-free gutters + RGB edge dilation)
      2. tex_meadow_watercolor_flow.png    (512x512, 100% seamless tileable watercolor cloud-shadow flow map with 1,100 wrapped brush dabs)
      3. tex_anime_reeds_flowers.png       (512x256, 2x1 accent atlas: wind-swept feathery pampas reeds + airy starry white meadow blossoms)
    Optionally outputs a 4-panel visual QA sheet when -QaOut is provided.
.PARAMETER OutDir
    Destination directory for the three generated PNG textures (default: "./out_textures").
.PARAMETER QaOut
    Optional file path for a 4-panel visual QA preview sheet (PNG). Leave empty to skip.
.PARAMETER Biome
    Built-in watercolor palette preset for tex_meadow_watercolor_flow.png:
      - "spring" (default): Vibrant Ghibli emerald meadow, sunlit golden-lime bands & cool teal cloud shadows.
      - "autumn": Warm sunlit wheat gold, amber mid-tones & muted russet-plum cloud shadows.
      - "snow": Pale frosted mint-sage, sunlit ivory mist & serene glacial periwinkle shadows.
    To customize colors further, edit the GetBiomePalette() RGB triplets below.
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File ./generate_anime_grass_textures.ps1 -OutDir "./out_textures"
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File ./generate_anime_grass_textures.ps1 -OutDir "./autumn_meadow" -Biome autumn -QaOut "./autumn_qa.png"
#>
param(
    [string]$OutDir = "./out_textures",
    [string]$QaOut = "",
    [ValidateSet("spring", "autumn", "snow")]
    [string]$Biome = "spring"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Add-Type -AssemblyName System.Drawing

$code = @'
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public class AnimeGrassTextureGenerator {
    // 1) Build 512x512 (2x2) Pure White Painterly Dry-Brush Grass Cards
    // Graceful curving gouache blades, natural gravity/wind arcs, airy gaps (~16%-18% fill),
    // strict bleed-free mipmap gutters, and RGB edge dilation for zero dark alpha fringes.
    public static void BuildGrassCardsAtlas(string outPath, out byte[] outBytes, out double[] fillPcts) {
        int size = 512;
        int cell = 256;
        outBytes = new byte[size * size * 4];
        fillPcts = new double[4];

        for (int idx = 0; idx < 4; idx++) {
            byte[] cellRgba;
            double fp;
            RenderDryBrushCardCell(cell, idx, out cellRgba, out fp);
            fillPcts[idx] = fp;
            int ox = (idx % 2) * cell;
            int oy = (idx / 2) * cell;
            Blit(outBytes, size, ox, oy, cellRgba, cell, cell);
        }

        using (Bitmap bmp = FromBytes(outBytes, size, size)) {
            bmp.Save(outPath, ImageFormat.Png);
        }
    }

    private static void RenderDryBrushCardCell(int sz, int variant, out byte[] outBgra, out double fillPct) {
        int hi = sz * 2; // 512x512 2x supersample per cell
        Random rng = new Random(2400 + variant * 197);

        using (Bitmap alpHi = new Bitmap(hi, hi, PixelFormat.Format32bppArgb))
        using (Bitmap rgbHi = new Bitmap(hi, hi, PixelFormat.Format32bppArgb)) {
            using (Graphics ga = Graphics.FromImage(alpHi))
            using (Graphics gr = Graphics.FromImage(rgbHi)) {
                ga.Clear(Color.Black);
                gr.Clear(Color.FromArgb(255, 242, 242, 242));
                ga.SmoothingMode = SmoothingMode.HighQuality;
                gr.SmoothingMode = SmoothingMode.HighQuality;

                // Blade spec: (baseXOffNorm, heightNorm, tipLeanXNorm, midCurveXNorm, baseWidthPx, tipDroopNorm, brightBias)
                double[][] blades;
                if (variant == 0) {
                    // Cell 0: Classic Lush Sweeping Fan (11 gracefully arching blades, staggered heights)
                    blades = new double[][] {
                        new double[] { -0.20, 0.56, -0.34, -0.10, 22, 0.08, 0.90 },
                        new double[] { -0.14, 0.78, -0.25, -0.05, 25, 0.06, 0.94 },
                        new double[] { -0.08, 0.90, -0.11,  0.02, 26, 0.04, 0.98 },
                        new double[] { -0.01, 0.93,  0.09, -0.03, 27, 0.05, 1.00 },
                        new double[] {  0.06, 0.84,  0.22,  0.04, 25, 0.07, 0.96 },
                        new double[] {  0.14, 0.70,  0.32,  0.09, 23, 0.09, 0.93 },
                        new double[] {  0.21, 0.50,  0.36,  0.12, 20, 0.10, 0.89 },
                        new double[] { -0.11, 0.48, -0.18, -0.04, 20, 0.06, 0.87 },
                        new double[] { -0.04, 0.62,  0.05, -0.04, 21, 0.04, 0.92 },
                        new double[] {  0.04, 0.58, -0.06,  0.05, 21, 0.05, 0.91 },
                        new double[] {  0.12, 0.44,  0.22,  0.06, 19, 0.07, 0.88 },
                    };
                } else if (variant == 1) {
                    // Cell 1: Wind-Combed Sweeping Meadow Tuft (10 directional breeze-bent blades -> align to wind_dir!)
                    blades = new double[][] {
                        new double[] { -0.24, 0.52,  0.08, -0.06, 21, 0.06, 0.89 },
                        new double[] { -0.17, 0.74,  0.16, -0.02, 24, 0.07, 0.94 },
                        new double[] { -0.10, 0.88,  0.26,  0.02, 26, 0.08, 0.98 },
                        new double[] { -0.03, 0.93,  0.34,  0.06, 26, 0.09, 1.00 },
                        new double[] {  0.04, 0.82,  0.39,  0.09, 25, 0.11, 0.96 },
                        new double[] {  0.11, 0.68,  0.40,  0.11, 22, 0.12, 0.92 },
                        new double[] {  0.18, 0.52,  0.38,  0.12, 20, 0.11, 0.89 },
                        new double[] { -0.14, 0.44,  0.04, -0.02, 19, 0.05, 0.86 },
                        new double[] { -0.02, 0.56,  0.19,  0.03, 21, 0.07, 0.91 },
                        new double[] {  0.08, 0.42,  0.26,  0.06, 19, 0.08, 0.88 },
                    };
                } else if (variant == 2) {
                    // Cell 2: Plush Soft Fountain Clump (12 soft arching blades)
                    blades = new double[][] {
                        new double[] { -0.23, 0.44, -0.36, -0.12, 21, 0.10, 0.88 },
                        new double[] { -0.17, 0.64, -0.30, -0.08, 24, 0.08, 0.92 },
                        new double[] { -0.10, 0.78, -0.18, -0.03, 25, 0.06, 0.96 },
                        new double[] { -0.03, 0.85, -0.04,  0.03, 26, 0.04, 0.99 },
                        new double[] {  0.04, 0.83,  0.12, -0.02, 26, 0.05, 1.00 },
                        new double[] {  0.11, 0.74,  0.24,  0.05, 24, 0.07, 0.95 },
                        new double[] {  0.18, 0.58,  0.34,  0.09, 22, 0.09, 0.91 },
                        new double[] {  0.24, 0.42,  0.37,  0.12, 19, 0.10, 0.87 },
                        new double[] { -0.14, 0.42, -0.04, -0.05, 20, 0.05, 0.86 },
                        new double[] { -0.05, 0.54,  0.08, -0.04, 21, 0.04, 0.91 },
                        new double[] {  0.05, 0.52, -0.07,  0.04, 21, 0.05, 0.90 },
                        new double[] {  0.14, 0.40,  0.18,  0.05, 19, 0.06, 0.87 },
                    };
                } else {
                    // Cell 3: Wild Meadow Tuft + Painterly Arching Wild Sprig
                    blades = new double[][] {
                        new double[] { -0.21, 0.54, -0.32, -0.09, 22, 0.08, 0.89 },
                        new double[] { -0.14, 0.76, -0.22, -0.04, 24, 0.06, 0.95 },
                        new double[] { -0.07, 0.86, -0.07,  0.02, 25, 0.04, 0.99 },
                        new double[] {  0.01, 0.70, -0.14,  0.04, 22, 0.06, 0.93 },
                        new double[] {  0.09, 0.80,  0.24,  0.05, 24, 0.08, 0.96 },
                        new double[] {  0.16, 0.64,  0.33,  0.09, 22, 0.09, 0.92 },
                        new double[] {  0.22, 0.46,  0.36,  0.11, 19, 0.10, 0.88 },
                        new double[] { -0.10, 0.46, -0.12, -0.03, 19, 0.05, 0.87 },
                        new double[] {  0.10, 0.44,  0.16,  0.04, 19, 0.06, 0.89 },
                    };
                }

                double cx = hi * 0.50;
                double baseY = hi + 8.0;

                // Strict 14px hi-res (=7px in 256px cell) transparent margin prevents 2x2 atlas mipmap seam bleed
                double xSafeScale = 0.84;
                double ySafeScale = 0.90;
                foreach (var b in blades) {
                    DrawGouacheCurvedBlade(ga, gr, rng,
                        cx + b[0] * hi * xSafeScale, baseY,
                        b[1] * hi * ySafeScale, b[2] * hi * xSafeScale, b[3] * hi * xSafeScale,
                        b[4] * 1.06, b[5] * hi * ySafeScale, b[6]);
                }

                if (variant == 3) {
                    DrawPainterlyMeadowSprig(ga, gr, rng, cx + hi * 0.02, baseY, hi * 0.84, hi * 0.14);
                }

                using (SolidBrush clr = new SolidBrush(Color.Black)) {
                    ga.FillRectangle(clr, 0, 0, 14, hi);
                    ga.FillRectangle(clr, hi - 14, 0, 14, hi);
                    ga.FillRectangle(clr, 0, 0, hi, 14);
                }

                // Subtle dry-brush bristle texture streaks carved lightly along upper blade edges
                for (int k = 0; k < 42; k++) {
                    float bx = (float)(cx + (rng.NextDouble() - 0.5) * hi * 0.72);
                    float by = (float)(hi * (0.14 + rng.NextDouble() * 0.74));
                    float bw = (float)(2.2 + rng.NextDouble() * 4.2);
                    float bh = (float)(12.0 + rng.NextDouble() * 26.0);
                    float ang = (float)((rng.NextDouble() - 0.5) * 44.0);
                    using (SolidBrush notch = new SolidBrush(Color.FromArgb(rng.Next(40, 105), 0, 0, 0))) {
                        var st = ga.Save();
                        ga.TranslateTransform(bx, by);
                        ga.RotateTransform(ang);
                        ga.FillEllipse(notch, -bw * 0.5f, -bh * 0.5f, bw, bh);
                        ga.Restore(st);
                    }
                }
            }

            using (Bitmap aLo = new Bitmap(sz, sz, PixelFormat.Format32bppArgb))
            using (Bitmap rLo = new Bitmap(sz, sz, PixelFormat.Format32bppArgb)) {
                using (Graphics g1 = Graphics.FromImage(aLo)) {
                    g1.InterpolationMode = InterpolationMode.HighQualityBicubic;
                    g1.DrawImage(alpHi, 0, 0, sz, sz);
                }
                using (Graphics g2 = Graphics.FromImage(rLo)) {
                    g2.InterpolationMode = InterpolationMode.HighQualityBicubic;
                    g2.DrawImage(rgbHi, 0, 0, sz, sz);
                }
                byte[] ab = GetBytes(aLo);
                byte[] rb = GetBytes(rLo);
                bool[] solid = new bool[sz * sz];
                for (int i = 0; i < sz * sz; i++) if (ab[i * 4] >= 115) solid[i] = true;
                DilateRgb(rb, solid, sz, sz, 64);

                outBgra = new byte[sz * sz * 4];
                int act = 0;
                for (int i = 0; i < sz * sz; i++) {
                    int o = i * 4;
                    byte a = ab[o];
                    if (a >= 115) act++;
                    byte lum = Math.Max((byte)208, rb[o + 2]);
                    outBgra[o]     = lum;
                    outBgra[o + 1] = lum;
                    outBgra[o + 2] = lum;
                    outBgra[o + 3] = a;
                }
                fillPct = 100.0 * act / (sz * sz);
            }
        }
    }

    private static void DrawGouacheCurvedBlade(
        Graphics ga, Graphics gr, Random rng,
        double x0, double y0, double h, double tipLeanX, double midCurveX,
        double baseW, double tipDroopY, double brightBias)
    {
        double p1x = x0 + tipLeanX * 0.22 + midCurveX * 0.85;
        double p1y = y0 - h * 0.42;
        double p2x = x0 + tipLeanX * 0.68 + midCurveX * 0.42;
        double p2y = y0 - h * 0.86;
        double p3x = x0 + tipLeanX;
        double p3y = y0 - h + tipDroopY;

        int segs = 24;
        PointF[] L = new PointF[segs + 1];
        PointF[] R = new PointF[segs + 1];
        double phase = rng.NextDouble() * 6.28;

        for (int s = 0; s <= segs; s++) {
            double t = (double)s / segs;
            double omt = 1.0 - t;
            double px = omt*omt*omt*x0 + 3*omt*omt*t*p1x + 3*omt*t*t*p2x + t*t*t*p3x;
            double py = omt*omt*omt*y0 + 3*omt*omt*t*p1y + 3*omt*t*t*p2y + t*t*t*p3y;
            double tx = 3*omt*omt*(p1x - x0) + 6*omt*t*(p2x - p1x) + 3*t*t*(p3x - p2x);
            double ty = 3*omt*omt*(p1y - y0) + 6*omt*t*(p2y - p1y) + 3*t*t*(p3y - p2y);
            double tl = Math.Max(0.001, Math.Sqrt(tx * tx + ty * ty));
            double nx = -ty / tl, ny = tx / tl;

            double belly = 1.0 + 0.18 * Math.Sin(t * Math.PI) * (1.0 - t);
            double taper = Math.Pow(Math.Max(0.0, 1.0 - t), 0.78);
            double brushWobble = 1.0 + 0.08 * Math.Sin(t * 16.0 + phase) + 0.05 * Math.Cos(t * 29.0 - phase);
            double hw = baseW * 0.5 * belly * taper * brushWobble;
            if (s == segs) hw = 0.9;

            L[s] = new PointF((float)(px - nx * hw), (float)(py - ny * hw));
            R[s] = new PointF((float)(px + nx * hw), (float)(py + ny * hw));
        }
        PointF[] poly = new PointF[(segs + 1) * 2];
        for (int s = 0; s <= segs; s++) poly[s] = L[s];
        for (int s = 0; s <= segs; s++) poly[segs + 1 + s] = R[segs - s];

        int botL = Clamp((int)(216 * brightBias));
        int topL = Clamp((int)(255 * Math.Min(1.0, brightBias + 0.04)));
        using (SolidBrush wa = new SolidBrush(Color.White))
        using (LinearGradientBrush wr = new LinearGradientBrush(
            new PointF((float)x0, (float)y0),
            new PointF((float)p3x, (float)p3y),
            Color.FromArgb(255, botL, botL, botL),
            Color.FromArgb(255, topL, topL, topL))) {
            ga.FillPolygon(wa, poly);
            gr.FillPolygon(wr, poly);
        }

        using (Pen hiPen = new Pen(Color.FromArgb(120, 255, 255, 255), (float)Math.Max(1.8, baseW * 0.22))) {
            hiPen.StartCap = LineCap.Round;
            hiPen.EndCap = LineCap.Round;
            gr.DrawBezier(hiPen,
                (float)(x0 + 1.5), (float)(y0 - h * 0.10),
                (float)(p1x + 1.0), (float)p1y,
                (float)(p2x + 0.5), (float)p2y,
                (float)p3x, (float)p3y);
        }
    }

    private static void DrawPainterlyMeadowSprig(Graphics ga, Graphics gr, Random rng, double x0, double y0, double h, double lean) {
        DrawGouacheCurvedBlade(ga, gr, rng, x0, y0, h, lean, -lean * 0.35, 7.5, h * 0.06, 0.92);

        double p1x = x0 + lean * 0.22 - lean * 0.30;
        double p1y = y0 - h * 0.42;
        double p2x = x0 + lean * 0.68 - lean * 0.14;
        double p2y = y0 - h * 0.86;
        double p3x = x0 + lean;
        double p3y = y0 - h + h * 0.06;

        int pairs = 7;
        for (int p = 1; p <= pairs; p++) {
            double t = 0.24 + 0.68 * ((double)p / (pairs + 0.5));
            double omt = 1.0 - t;
            double sx = omt*omt*omt*x0 + 3*omt*omt*t*p1x + 3*omt*t*t*p2x + t*t*t*p3x;
            double sy = omt*omt*omt*y0 + 3*omt*omt*t*p1y + 3*omt*t*t*p2y + t*t*t*p3y;
            double sizeScale = Math.Sin(Math.Min(1.0, (double)p / pairs) * Math.PI * 0.85 + 0.22);
            double lLen = (18.0 + 20.0 * sizeScale) * (1.0 - t * 0.38);
            double lWid = lLen * 0.42;

            for (int side = -1; side <= 1; side += 2) {
                double offY = (side == 1) ? -5.0 : 0.0;
                double ang = (side == -1) ? (-135.0 + t * 24.0) : (-45.0 - t * 18.0);
                int lum = Clamp((int)(234 + t * 20));
                using (SolidBrush br = new SolidBrush(Color.FromArgb(255, lum, lum, lum)))
                using (SolidBrush ba = new SolidBrush(Color.White)) {
                    var st1 = gr.Save();
                    gr.TranslateTransform((float)sx, (float)(sy + offY));
                    gr.RotateTransform((float)ang);
                    gr.FillEllipse(br, 0f, (float)(-lWid * 0.5), (float)lLen, (float)lWid);
                    gr.Restore(st1);

                    var st2 = ga.Save();
                    ga.TranslateTransform((float)sx, (float)(sy + offY));
                    ga.RotateTransform((float)ang);
                    ga.FillEllipse(ba, 0f, (float)(-lWid * 0.5), (float)lLen, (float)lWid);
                    ga.Restore(st2);
                }
            }
        }
    }

    // Customizable Biome Palettes (shadowRGB, midRGB, sunlitRGB, coolAccentRGB)
    // Easily create autumn meadows, frostfields, lavender plains, or alien biomes by swapping these 4 colors!
    private static double[][] GetBiomePalette(string biome) {
        string key = (biome ?? "spring").ToLowerInvariant();
        if (key == "autumn") {
            return new double[][] {
                new double[] { 126,  68,  48 }, // Cloud-shadow valley: warm russet-umber
                new double[] { 206, 138,  52 }, // Mid meadow: golden-amber field
                new double[] { 246, 208,  84 }, // Sunlit warm ribbon: luminous harvest gold
                new double[] {  92,  64,  88 }, // Cool shadow pocket: soft plum dusk
            };
        } else if (key == "snow") {
            return new double[][] {
                new double[] {  96, 134, 158 }, // Cloud-shadow valley: crisp glacial blue
                new double[] { 168, 202, 198 }, // Mid frost meadow: muted winter sage-ice
                new double[] { 234, 244, 240 }, // Sunlit warm ribbon: sunlit frost ivory
                new double[] { 108, 128, 184 }, // Cool shadow pocket: pale periwinkle mist
            };
        }
        // Default "spring": Classic Studio Ghibli / BotW lush emerald & sunlit golden-lime meadow
        return new double[][] {
            new double[] {  22, 116, 102 }, // Cloud-shadow valley: clean translucent teal-emerald shadow
            new double[] {  74, 186,  62 }, // Mid spring meadow: luminous vibrant spring green
            new double[] { 186, 234,  58 }, // Sunlit warm ribbon: radiant sunlit golden-lime band
            new double[] {  20, 134, 132 }, // Cool shadow pocket: dreamy cool cyan-teal drift
        };
    }

    // 2) Build 512x512 100% Seamless Watercolor Meadow Cloud-Flow Map
    public static void BuildWatercolorFlowMap(string outPath, string biome, out byte[] outBytes, out double seamH, out double seamV) {
        int sz = 512;
        double[] field = new double[sz * sz];
        double[] coolField = new double[sz * sz];
        double[][] pal = GetBiomePalette(biome);

        double twoPi = Math.PI * 2.0;
        for (int y = 0; y < sz; y++) {
            double v = (double)y / sz;
            for (int x = 0; x < sz; x++) {
                double u = (double)x / sz;
                double d1 = Math.Sin((u * 1.0 + v * 1.0) * twoPi + 0.65 * Math.Sin((u * 2.0 - v * 1.0) * twoPi));
                double d2 = Math.Sin((u * 2.0 - v * 1.0) * twoPi + 0.9) * 0.42;
                double d3 = Math.Cos((u * 1.0 - v * 2.0) * twoPi + 1.5) * 0.28;
                double d4 = Math.Sin((u * 3.0 + v * 2.0) * twoPi + 2.2) * 0.14;
                double val = (d1 * 0.58 + d2 * 0.23 + d3 * 0.12 + d4 * 0.07) * 0.5 + 0.5;
                field[y * sz + x] = Math.Max(0.0, Math.Min(1.0, val));

                double c1 = Math.Sin((u * 1.0 - v * 1.0) * twoPi + 1.9 + 0.55 * Math.Cos((u * 2.0 + v * 2.0) * twoPi));
                double c2 = Math.Cos((u * 2.0 + v * 1.0) * twoPi - 0.4) * 0.38;
                coolField[y * sz + x] = Math.Max(0.0, Math.Min(1.0, (c1 * 0.72 + c2 * 0.28) * 0.5 + 0.5));
            }
        }

        using (Bitmap bmp = new Bitmap(sz, sz, PixelFormat.Format32bppArgb)) {
            byte[] baseBuf = new byte[sz * sz * 4];
            for (int i = 0; i < sz * sz; i++) {
                double t = field[i];
                double ct = coolField[i];
                double r, g, b;
                if (t < 0.48) {
                    double k = t / 0.48;
                    k = k * k * (3.0 - 2.0 * k);
                    r = Lerp(pal[0][0], pal[1][0], k);
                    g = Lerp(pal[0][1], pal[1][1], k);
                    b = Lerp(pal[0][2], pal[1][2], k);
                } else {
                    double k = (t - 0.48) / 0.52;
                    k = k * k * (3.0 - 2.0 * k);
                    r = Lerp(pal[1][0], pal[2][0], k);
                    g = Lerp(pal[1][1], pal[2][1], k);
                    b = Lerp(pal[1][2], pal[2][2], k);
                }
                double coolMix = (1.0 - t) * ct * 0.36;
                r = Lerp(r, pal[3][0], coolMix);
                g = Lerp(g, pal[3][1], coolMix);
                b = Lerp(b, pal[3][2], coolMix);

                int o = i * 4;
                baseBuf[o + 2] = (byte)Clamp((int)r);
                baseBuf[o + 1] = (byte)Clamp((int)g);
                baseBuf[o + 0] = (byte)Clamp((int)b);
                baseBuf[o + 3] = 255;
            }

            using (Bitmap initBmp = FromBytes(baseBuf, sz, sz))
            using (Graphics g = Graphics.FromImage(bmp)) {
                g.DrawImage(initBmp, 0, 0);
                g.SmoothingMode = SmoothingMode.HighQuality;

                // 1,100 torus-wrapped painterly watercolor brush dabs (100% seamless tiling)
                Random rng = new Random(919);
                for (int s = 0; s < 1100; s++) {
                    float cx = (float)(rng.NextDouble() * sz);
                    float cy = (float)(rng.NextDouble() * sz);
                    int ix = ((int)cx) % sz;
                    int iy = ((int)cy) % sz;
                    int so = (iy * sz + ix) * 4;
                    int br = baseBuf[so + 2], bg = baseBuf[so + 1], bb = baseBuf[so];
                    int shift = (int)((rng.NextDouble() - 0.5) * 30.0);
                    Color col = Color.FromArgb(
                        rng.Next(24, 58),
                        Clamp(br + shift),
                        Clamp(bg + (int)(shift * 0.72)),
                        Clamp(bb - (int)(shift * 0.35)));

                    float bw = (float)(32.0 + rng.NextDouble() * 82.0);
                    float bh = (float)(9.0 + rng.NextDouble() * 20.0);
                    float ang = (float)(-30.0 + (rng.NextDouble() - 0.5) * 24.0);

                    using (SolidBrush brush = new SolidBrush(col)) {
                        for (int wy = -1; wy <= 1; wy++) {
                            for (int wx = -1; wx <= 1; wx++) {
                                float px = cx + wx * sz;
                                float py = cy + wy * sz;
                                if (px < -100 || px > sz + 100 || py < -100 || py > sz + 100) continue;
                                var state = g.Save();
                                g.TranslateTransform(px, py);
                                g.RotateTransform(ang);
                                g.FillEllipse(brush, -bw * 0.5f, -bh * 0.5f, bw, bh);
                                g.Restore(state);
                            }
                        }
                    }
                }
            }

            outBytes = GetBytes(bmp);
            double sh = 0, sv = 0;
            for (int y = 0; y < sz; y++) {
                int l = (y * sz + 0) * 4, r = (y * sz + sz - 1) * 4;
                sh += Math.Abs(outBytes[l] - outBytes[r]) + Math.Abs(outBytes[l + 1] - outBytes[r + 1]) + Math.Abs(outBytes[l + 2] - outBytes[r + 2]);
            }
            for (int x = 0; x < sz; x++) {
                int t = (0 * sz + x) * 4, b = ((sz - 1) * sz + x) * 4;
                sv += Math.Abs(outBytes[t] - outBytes[b]) + Math.Abs(outBytes[t + 1] - outBytes[b + 1]) + Math.Abs(outBytes[t + 2] - outBytes[b + 2]);
            }
            seamH = sh / (sz * 3.0);
            seamV = sv / (sz * 3.0);

            bmp.Save(outPath, ImageFormat.Png);
        }
    }

    // 3) Build 512x256 (2x1) Accent Atlas:
    // Left  (256x256, Cell 0): Wind-swept feathery creamy-white & soft-lavender pampas reed plumes
    // Right (256x256, Cell 1): Ethereal airy spray of tiny starry white baby's-breath meadow blossoms
    public static void BuildReedsAndFlowersCard(string outPath, out byte[] outBytes) {
        int w = 512, h = 256;
        int cell = 256;
        byte[] cReed, cFlw;
        RenderPampasReedCell(cell, out cReed);
        RenderStarryFlowersCell(cell, out cFlw);

        outBytes = new byte[w * h * 4];
        Blit(outBytes, w, 0, 0, cReed, cell, cell);
        Blit(outBytes, w, cell, 0, cFlw, cell, cell);

        using (Bitmap bmp = FromBytes(outBytes, w, h)) {
            bmp.Save(outPath, ImageFormat.Png);
        }
    }

    private static void RenderPampasReedCell(int sz, out byte[] outBgra) {
        int hi = sz * 2;
        Random rng = new Random(881);
        using (Bitmap rgbHi = new Bitmap(hi, hi, PixelFormat.Format32bppArgb))
        using (Bitmap alpHi = new Bitmap(hi, hi, PixelFormat.Format32bppArgb)) {
            using (Graphics gr = Graphics.FromImage(rgbHi))
            using (Graphics ga = Graphics.FromImage(alpHi)) {
                gr.Clear(Color.FromArgb(255, 226, 228, 240));
                ga.Clear(Color.Black);
                gr.SmoothingMode = SmoothingMode.HighQuality;
                ga.SmoothingMode = SmoothingMode.HighQuality;

                // Basal arching meadow leaves so reeds nest seamlessly inside the grass sea
                DrawColoredCurvedBlade(ga, gr, hi * 0.22, hi + 6, hi * 0.44, hi * 0.18, -hi * 0.04, 14,
                    Color.FromArgb(255, 52, 152, 68), Color.FromArgb(255, 112, 198, 76));
                DrawColoredCurvedBlade(ga, gr, hi * 0.40, hi + 6, hi * 0.50, hi * 0.24, -hi * 0.02, 15,
                    Color.FromArgb(255, 48, 146, 70), Color.FromArgb(255, 122, 206, 78));
                DrawColoredCurvedBlade(ga, gr, hi * 0.56, hi + 6, hi * 0.42, hi * 0.22,  hi * 0.02, 13,
                    Color.FromArgb(255, 44, 138, 72), Color.FromArgb(255, 98, 186, 74));

                double[][] plumes = new double[][] {
                    new double[] { hi * 0.20, hi * 0.46, hi * 0.14, 155, 36, 0.92, 1.0 },
                    new double[] { hi * 0.34, hi * 0.24, hi * 0.20, 188, 42, 1.08, 0.0 },
                    new double[] { hi * 0.46, hi * 0.36, hi * 0.22, 172, 38, 1.00, 0.3 },
                    new double[] { hi * 0.54, hi * 0.54, hi * 0.18, 138, 32, 0.85, 0.7 },
                };

                foreach (var pl in plumes) {
                    double bx = pl[0], pyStart = pl[1], sLean = pl[2], pLen = pl[3], sc = pl[5], shadBias = pl[6];
                    double stemH = (hi + 6.0) - pyStart;

                    DrawColoredCurvedBlade(ga, gr, bx, hi + 6.0, stemH * 1.04, sLean, -sLean * 0.32, 7.5 * sc,
                        Color.FromArgb(255, 48, 144, 72), Color.FromArgb(255, 118, 192, 92));

                    double ax = bx + sLean;
                    double ay = pyStart;

                    for (int pass = 0; pass < 2; pass++) {
                        int count = (pass == 0) ? 26 : 32;
                        for (int w = 0; w < count; w++) {
                            double u = (double)w / Math.Max(1, count - 1);
                            double sx = ax + u * pLen * 0.58 + (rng.NextDouble() - 0.5) * 14.0 * sc;
                            double sy = ay - u * pLen * 0.24 + ((pass == 0) ? (5.0 + rng.NextDouble() * 14.0) : (-10.0 + rng.NextDouble() * 14.0)) * sc;

                            double wLen = (pLen * 0.34 + rng.NextDouble() * pLen * 0.34) * (1.0 - u * 0.42);
                            double wBase = (5.5 + rng.NextDouble() * 6.0) * sc * (1.0 - u * 0.35);
                            double angleDeg = -12.0 - u * 10.0 + (rng.NextDouble() - 0.5) * 20.0;
                            double rad = angleDeg * Math.PI / 180.0;
                            double ex = sx + Math.Cos(rad) * wLen;
                            double ey = sy + Math.Sin(rad) * wLen;
                            double cx1 = sx + Math.Cos(rad) * wLen * 0.52;
                            double cy1 = sy + Math.Sin(rad) * wLen * 0.52 - 4.0 * sc;
                            double eyFinal = ey + 5.0 * sc * rng.NextDouble();

                            Color fc;
                            if (pass == 0) {
                                int lv = (int)(198 + rng.Next(0, 22) - shadBias * 14);
                                fc = Color.FromArgb(255, Clamp(lv), Clamp(lv - 4), Clamp(lv + 26));
                            } else {
                                if (shadBias > 0.75 && u < 0.45) {
                                    fc = Color.FromArgb(255, 226, 224, 244);
                                } else {
                                    fc = Color.FromArgb(255, 254, 253, 248);
                                }
                            }
                            DrawFeatherWisp(ga, gr, sx, sy, cx1, cy1, ex, eyFinal, wBase, fc);
                        }
                    }
                }
            }
            outBgra = FinalizeColoredCell(rgbHi, alpHi, sz);
        }
    }

    private static void DrawFeatherWisp(Graphics ga, Graphics gr, double x0, double y0, double cx, double cy, double x1, double y1, double baseW, Color col) {
        int segs = 8;
        PointF[] L = new PointF[segs + 1], R = new PointF[segs + 1];
        for (int s = 0; s <= segs; s++) {
            double t = (double)s / segs, omt = 1.0 - t;
            double px = omt*omt*x0 + 2*omt*t*cx + t*t*x1;
            double py = omt*omt*y0 + 2*omt*t*cy + t*t*y1;
            double tx = 2*omt*(cx - x0) + 2*t*(x1 - cx);
            double ty = 2*omt*(cy - y0) + 2*t*(y1 - cy);
            double tl = Math.Max(0.001, Math.Sqrt(tx * tx + ty * ty));
            double nx = -ty / tl, ny = tx / tl;
            double hw = baseW * 0.5 * Math.Sin(Math.Min(1.0, t * 1.15 + 0.15) * Math.PI * 0.5) * Math.Pow(Math.Max(0.0, 1.0 - t), 0.75);
            if (s == segs) hw = 0.6;
            L[s] = new PointF((float)(px - nx * hw), (float)(py - ny * hw));
            R[s] = new PointF((float)(px + nx * hw), (float)(py + ny * hw));
        }
        PointF[] poly = new PointF[(segs + 1) * 2];
        for (int s = 0; s <= segs; s++) poly[s] = L[s];
        for (int s = 0; s <= segs; s++) poly[segs + 1 + s] = R[segs - s];
        using (SolidBrush br = new SolidBrush(col))
        using (SolidBrush ba = new SolidBrush(Color.White)) {
            gr.FillPolygon(br, poly);
            ga.FillPolygon(ba, poly);
        }
    }

    private static void RenderStarryFlowersCell(int sz, out byte[] outBgra) {
        int hi = sz * 2;
        Random rng = new Random(997);
        using (Bitmap rgbHi = new Bitmap(hi, hi, PixelFormat.Format32bppArgb))
        using (Bitmap alpHi = new Bitmap(hi, hi, PixelFormat.Format32bppArgb)) {
            using (Graphics gr = Graphics.FromImage(rgbHi))
            using (Graphics ga = Graphics.FromImage(alpHi)) {
                gr.Clear(Color.FromArgb(255, 114, 188, 86));
                ga.Clear(Color.Black);
                gr.SmoothingMode = SmoothingMode.HighQuality;
                ga.SmoothingMode = SmoothingMode.HighQuality;

                DrawColoredCurvedBlade(ga, gr, hi * 0.30, hi + 6, hi * 0.42, -hi * 0.16, -hi * 0.04, 14,
                    Color.FromArgb(255, 58, 162, 68), Color.FromArgb(255, 128, 208, 76));
                DrawColoredCurvedBlade(ga, gr, hi * 0.52, hi + 6, hi * 0.48,  hi * 0.12,  hi * 0.03, 14,
                    Color.FromArgb(255, 52, 156, 68), Color.FromArgb(255, 120, 202, 74));
                DrawColoredCurvedBlade(ga, gr, hi * 0.68, hi + 6, hi * 0.38,  hi * 0.18,  hi * 0.05, 13,
                    Color.FromArgb(255, 54, 154, 70), Color.FromArgb(255, 112, 194, 74));

                double[][] sprays = new double[][] {
                    new double[] { 0.30, 0.46, -0.20, -0.06, 3 },
                    new double[] { 0.36, 0.66, -0.14, -0.04, 3 },
                    new double[] { 0.43, 0.78, -0.05,  0.03, 4 },
                    new double[] { 0.50, 0.72,  0.05, -0.02, 3 },
                    new double[] { 0.57, 0.64,  0.15,  0.04, 3 },
                    new double[] { 0.64, 0.48,  0.22,  0.06, 3 },
                    new double[] { 0.38, 0.40, -0.10, -0.03, 2 },
                    new double[] { 0.48, 0.50,  0.02,  0.02, 3 },
                    new double[] { 0.58, 0.42,  0.12,  0.03, 2 },
                    new double[] { 0.44, 0.34, -0.04, -0.01, 2 },
                };

                foreach (var sp in sprays) {
                    double bx = sp[0] * hi, bh = sp[1] * hi, lean = sp[2] * hi, curv = sp[3] * hi;
                    int cnt = (int)sp[4];
                    double by = hi + 6.0;
                    DrawColoredCurvedBlade(ga, gr, bx, by, bh, lean, curv, 6.2,
                        Color.FromArgb(255, 58, 160, 68), Color.FromArgb(255, 136, 210, 86));

                    double tx = bx + lean;
                    double ty = by - bh;

                    for (int b = 0; b < cnt; b++) {
                        double ox = (b == 0) ? 0.0 : ((rng.NextDouble() - 0.5) * 44.0);
                        double oy = (b == 0) ? 0.0 : ((rng.NextDouble() - 0.35) * 34.0);
                        double fx = tx + ox;
                        double fy = ty + oy;
                        if (b > 0) {
                            using (Pen tp = new Pen(Color.FromArgb(255, 114, 194, 82), 3.0f))
                            using (Pen ta = new Pen(Color.White, 3.0f)) {
                                gr.DrawLine(tp, (float)(tx - ox * 0.1), (float)(ty + 14.0), (float)fx, (float)fy);
                                ga.DrawLine(ta, (float)(tx - ox * 0.1), (float)(ty + 14.0), (float)fx, (float)fy);
                            }
                        }

                        double rBase = (b == 0) ? (8.5 + rng.NextDouble() * 3.0) : (6.0 + rng.NextDouble() * 3.0);
                        Color petalCol = (rng.NextDouble() < 0.25)
                            ? Color.FromArgb(255, 240, 246, 252)
                            : Color.FromArgb(255, 254, 254, 247);
                        Color coreCol = (rng.NextDouble() < 0.65)
                            ? Color.FromArgb(255, 248, 232, 138)
                            : Color.FromArgb(255, 212, 238, 166);

                        using (SolidBrush pw = new SolidBrush(petalCol))
                        using (SolidBrush pc = new SolidBrush(coreCol))
                        using (SolidBrush ba = new SolidBrush(Color.White)) {
                            int petals = 4 + rng.Next(0, 2);
                            double a0 = rng.NextDouble() * Math.PI * 2.0;
                            for (int p = 0; p < petals; p++) {
                                double a = a0 + p * Math.PI * 2.0 / petals + (rng.NextDouble() - 0.5) * 0.28;
                                float px = (float)(fx + Math.Cos(a) * rBase * 0.68);
                                float py = (float)(fy + Math.Sin(a) * rBase * 0.54);
                                float prx = (float)(rBase * (0.48 + rng.NextDouble() * 0.16));
                                float pry = (float)(rBase * (0.40 + rng.NextDouble() * 0.16));
                                gr.FillEllipse(pw, px - prx, py - pry, prx * 2, pry * 2);
                                ga.FillEllipse(ba, px - prx, py - pry, prx * 2, pry * 2);
                            }
                            float cr = (float)(rBase * 0.36);
                            gr.FillEllipse(pc, (float)fx - cr, (float)fy - cr, cr * 2, cr * 2);
                            ga.FillEllipse(ba, (float)fx - cr, (float)fy - cr, cr * 2, cr * 2);
                        }
                    }
                }
            }
            outBgra = FinalizeColoredCell(rgbHi, alpHi, sz);
        }
    }

    private static void DrawColoredCurvedBlade(Graphics ga, Graphics gr, double x0, double y0, double h, double lean, double curv, double baseW, Color cBot, Color cTop) {
        double p1x = x0 + lean * 0.22 + curv * 0.85, p1y = y0 - h * 0.44;
        double p2x = x0 + lean * 0.68 + curv * 0.35, p2y = y0 - h * 0.84;
        double p3x = x0 + lean, p3y = y0 - h;
        int segs = 16;
        PointF[] L = new PointF[segs + 1], R = new PointF[segs + 1];
        for (int s = 0; s <= segs; s++) {
            double t = (double)s / segs, omt = 1.0 - t;
            double px = omt*omt*omt*x0 + 3*omt*omt*t*p1x + 3*omt*t*t*p2x + t*t*t*p3x;
            double py = omt*omt*omt*y0 + 3*omt*omt*t*p1y + 3*omt*t*t*p2y + t*t*t*p3y;
            double tx = 3*omt*omt*(p1x - x0) + 6*omt*t*(p2x - p1x) + 3*t*t*(p3x - p2x);
            double ty = 3*omt*omt*(p1y - y0) + 6*omt*t*(p2y - p1y) + 3*t*t*(p3y - p2y);
            double tl = Math.Max(0.001, Math.Sqrt(tx * tx + ty * ty));
            double nx = -ty / tl, ny = tx / tl;
            double hw = baseW * 0.5 * Math.Pow(Math.Max(0.0, 1.0 - t), 0.65);
            if (s == segs) hw = 0.8;
            L[s] = new PointF((float)(px - nx * hw), (float)(py - ny * hw));
            R[s] = new PointF((float)(px + nx * hw), (float)(py + ny * hw));
        }
        PointF[] poly = new PointF[(segs + 1) * 2];
        for (int s = 0; s <= segs; s++) poly[s] = L[s];
        for (int s = 0; s <= segs; s++) poly[segs + 1 + s] = R[segs - s];
        using (SolidBrush wa = new SolidBrush(Color.White))
        using (LinearGradientBrush wr = new LinearGradientBrush(new PointF((float)x0, (float)y0), new PointF((float)p3x, (float)p3y), cBot, cTop)) {
            ga.FillPolygon(wa, poly);
            gr.FillPolygon(wr, poly);
        }
    }

    private static byte[] FinalizeColoredCell(Bitmap rgbHi, Bitmap alpHi, int sz) {
        using (Bitmap rLo = new Bitmap(sz, sz, PixelFormat.Format32bppArgb))
        using (Bitmap aLo = new Bitmap(sz, sz, PixelFormat.Format32bppArgb)) {
            using (Graphics g1 = Graphics.FromImage(rLo)) { g1.InterpolationMode = InterpolationMode.HighQualityBicubic; g1.DrawImage(rgbHi, 0, 0, sz, sz); }
            using (Graphics g2 = Graphics.FromImage(aLo)) { g2.InterpolationMode = InterpolationMode.HighQualityBicubic; g2.DrawImage(alpHi, 0, 0, sz, sz); }
            byte[] rb = GetBytes(rLo);
            byte[] ab = GetBytes(aLo);
            bool[] solid = new bool[sz * sz];
            for (int i = 0; i < sz * sz; i++) if (ab[i * 4] >= 115) solid[i] = true;
            DilateRgb(rb, solid, sz, sz, 128);
            byte[] res = new byte[sz * sz * 4];
            for (int i = 0; i < sz * sz; i++) {
                int o = i * 4;
                res[o] = rb[o]; res[o + 1] = rb[o + 1]; res[o + 2] = rb[o + 2]; res[o + 3] = ab[o];
            }
            return res;
        }
    }

    public static void BuildQaSheet(byte[] cards, byte[] flow, byte[] acc, string biome, string outPath) {
        int pad = 16;
        int w = 1024 + pad * 3;
        int h = 512 + 256 + pad * 4;
        using (Bitmap canvas = new Bitmap(w, h, PixelFormat.Format24bppRgb))
        using (Graphics g = Graphics.FromImage(canvas)) {
            g.Clear(Color.FromArgb(20, 26, 34));
            using (Bitmap bCards = CompositeOnBg(cards, 512, 512, Color.FromArgb(255, 22, 50, 42)))
            using (Bitmap bFlow  = FromBytes(flow, 512, 512))
            using (Bitmap bAcc   = CompositeOnBg(acc, 512, 256, Color.FromArgb(255, 26, 98, 92)))
            using (Bitmap bSim   = SimulateAnimeMeadow(cards, flow, acc, 512, 256)) {
                g.DrawImage(bCards, pad, pad);
                g.DrawImage(bFlow,  pad * 2 + 512, pad);
                g.DrawImage(bAcc,   pad, pad * 2 + 512);
                g.DrawImage(bSim,   pad * 2 + 512, pad * 2 + 512);
            }
            using (Font f = new Font("Arial", 13, FontStyle.Bold))
            using (Brush bg = new SolidBrush(Color.FromArgb(190, 14, 20, 26)))
            using (Brush fg = new SolidBrush(Color.White)) {
                g.FillRectangle(bg, pad + 6, pad + 6, 400, 24);
                g.DrawString("1. Curved Gouache Grass Cards (512x512, 2x2)", f, fg, pad + 10, pad + 8);
                g.FillRectangle(bg, pad * 2 + 518, pad + 6, 435, 24);
                g.DrawString("2. Seamless Watercolor Flow (" + biome + ", 512x512)", f, fg, pad * 2 + 522, pad + 8);
                g.FillRectangle(bg, pad + 6, pad * 2 + 518, 415, 24);
                g.DrawString("3. Feathered Pampas Reeds + Starry Blossoms (2x1)", f, fg, pad + 10, pad * 2 + 520);
                g.FillRectangle(bg, pad * 2 + 518, pad * 2 + 518, 370, 24);
                g.DrawString("4. Simulated Combined Anime Hill Preview", f, fg, pad * 2 + 522, pad * 2 + 520);
            }
            canvas.Save(outPath, ImageFormat.Png);
        }
    }

    private static Bitmap SimulateAnimeMeadow(byte[] cards, byte[] flow, byte[] acc, int sw, int sh) {
        byte[] buf = new byte[sw * sh * 4];
        for (int y = 0; y < sh; y++) {
            for (int x = 0; x < sw; x++) {
                double u = (double)x / sw;
                double hillY = 0.28 + 0.14 * Math.Sin(u * 3.4 - 0.5) + 0.08 * u;
                double v = (double)y / sh;
                int o = (y * sw + x) * 4;
                if (v < hillY) {
                    buf[o + 2] = (byte)Lerp(24, 118, v / Math.Max(0.01, hillY));
                    buf[o + 1] = (byte)Lerp(122, 198, v / Math.Max(0.01, hillY));
                    buf[o + 0] = (byte)Lerp(214, 244, v / Math.Max(0.01, hillY));
                    buf[o + 3] = 255;
                } else {
                    int fx = (x * 512 / sw) % 512;
                    int fy = (y * 512 / sh) % 512;
                    int fo = (fy * 512 + fx) * 4;
                    buf[o + 2] = flow[fo + 2]; buf[o + 1] = flow[fo + 1]; buf[o] = flow[fo]; buf[o + 3] = 255;
                }
            }
        }
        Random rng = new Random(444);
        for (int r = 0; r < 24; r++) {
            double depth = (double)r / 23.0;
            int cnt = 28;
            for (int c = 0; c < cnt; c++) {
                double u = (c + rng.NextDouble()) / cnt;
                double hillY = 0.28 + 0.14 * Math.Sin(u * 3.4 - 0.5) + 0.08 * u;
                double cy = (hillY + depth * (1.06 - hillY)) * sh;
                double cx = u * sw;
                int cardSz = (int)(38 + depth * 46);
                int variant = rng.Next(0, 4);
                int cellOx = (variant % 2) * 256, cellOy = (variant / 2) * 256;
                bool flip = (variant != 1) && (rng.NextDouble() < 0.5);
                int fx = Math.Max(0, Math.Min(511, (int)(cx * 512 / sw)));
                int fy = Math.Max(0, Math.Min(511, (int)(cy * 512 / sh)));
                int fo = (fy * 512 + fx) * 4;
                double cr = flow[fo + 2], cg = flow[fo + 1], cb = flow[fo];

                for (int py = 0; py < cardSz; py++) {
                    int dy = (int)cy - cardSz + py;
                    if (dy < 0 || dy >= sh) continue;
                    int sy = cellOy + py * 255 / Math.Max(1, cardSz - 1);
                    double hNorm = 1.0 - (double)py / cardSz;
                    for (int px = 0; px < cardSz; px++) {
                        int dx = (int)cx - cardSz / 2 + px;
                        if (dx < 0 || dx >= sw) continue;
                        int sxLocal = px * 255 / Math.Max(1, cardSz - 1);
                        if (flip) sxLocal = 255 - sxLocal;
                        int so = (sy * 512 + (cellOx + sxLocal)) * 4;
                        if (cards[so + 3] < 115) continue;
                        double brushTone = cards[so + 2] / 255.0;
                        double lift = (0.94 + 0.10 * hNorm) * (0.90 + 0.12 * brushTone);
                        int doff = (dy * sw + dx) * 4;
                        buf[doff + 2] = (byte)Clamp((int)(cr * lift));
                        buf[doff + 1] = (byte)Clamp((int)(cg * lift));
                        buf[doff + 0] = (byte)Clamp((int)(cb * lift));
                    }
                }
            }
        }
        for (int k = 0; k < 30; k++) {
            bool isReed = k < 14;
            double u = isReed ? (0.04 + rng.NextDouble() * 0.44) : (0.14 + rng.NextDouble() * 0.80);
            double hillY = 0.28 + 0.14 * Math.Sin(u * 3.4 - 0.5) + 0.08 * u;
            double cy = (hillY + (isReed ? (0.02 + rng.NextDouble() * 0.24) : (0.24 + rng.NextDouble() * 0.68)) * (1.0 - hillY)) * sh;
            double cx = u * sw;
            int cardSz = isReed ? (int)(48 + rng.NextDouble() * 24) : (int)(36 + rng.NextDouble() * 24);
            int axOff = isReed ? 0 : 256;
            for (int py = 0; py < cardSz; py++) {
                int dy = (int)cy - cardSz + py;
                if (dy < 0 || dy >= sh) continue;
                int sy = py * 255 / Math.Max(1, cardSz - 1);
                for (int px = 0; px < cardSz; px++) {
                    int dx = (int)cx - cardSz / 2 + px;
                    if (dx < 0 || dx >= sw) continue;
                    int sx = axOff + px * 255 / Math.Max(1, cardSz - 1);
                    int so = (sy * 512 + sx) * 4;
                    if (acc[so + 3] < 115) continue;
                    int doff = (dy * sw + dx) * 4;
                    buf[doff + 2] = acc[so + 2]; buf[doff + 1] = acc[so + 1]; buf[doff + 0] = acc[so];
                }
            }
        }
        return FromBytes(buf, sw, sh);
    }

    private static Bitmap CompositeOnBg(byte[] bgra, int w, int h, Color bg) {
        byte[] outB = new byte[w * h * 4];
        for (int i = 0; i < w * h; i++) {
            int o = i * 4;
            bool keep = bgra[o + 3] >= 115;
            outB[o]     = keep ? bgra[o]     : bg.B;
            outB[o + 1] = keep ? bgra[o + 1] : bg.G;
            outB[o + 2] = keep ? bgra[o + 2] : bg.R;
            outB[o + 3] = 255;
        }
        return FromBytes(outB, w, h);
    }

    private static double Lerp(double a, double b, double t) { return a + (b - a) * Math.Max(0.0, Math.Min(1.0, t)); }
    private static int Clamp(int v) { return v < 0 ? 0 : (v > 255 ? 255 : v); }
    private static void Blit(byte[] dst, int dw, int ox, int oy, byte[] src, int sw, int sh) {
        for (int y = 0; y < sh; y++) Buffer.BlockCopy(src, y * sw * 4, dst, ((oy + y) * dw + ox) * 4, sw * 4);
    }
    private static byte[] GetBytes(Bitmap bmp) {
        Rectangle r = new Rectangle(0, 0, bmp.Width, bmp.Height);
        BitmapData d = bmp.LockBits(r, ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
        byte[] b = new byte[Math.Abs(d.Stride) * bmp.Height];
        Marshal.Copy(d.Scan0, b, 0, b.Length);
        bmp.UnlockBits(d);
        return b;
    }
    private static Bitmap FromBytes(byte[] b, int w, int h) {
        Bitmap bmp = new Bitmap(w, h, PixelFormat.Format32bppArgb);
        Rectangle r = new Rectangle(0, 0, w, h);
        BitmapData d = bmp.LockBits(r, ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
        Marshal.Copy(b, 0, d.Scan0, b.Length);
        bmp.UnlockBits(d);
        return bmp;
    }
    private static void DilateRgb(byte[] bgra, bool[] validInit, int w, int h, int maxPasses) {
        bool[] valid = (bool[])validInit.Clone();
        bool[] nextValid = new bool[w * h];
        byte[] nextRgb = (byte[])bgra.Clone();
        int[] dx = { -1, 1, 0, 0, -1, 1, -1, 1 };
        int[] dy = { 0, 0, -1, 1, -1, -1, 1, 1 };
        for (int p = 0; p < maxPasses; p++) {
            Array.Copy(valid, nextValid, valid.Length);
            bool any = false;
            for (int y = 0; y < h; y++) {
                for (int x = 0; x < w; x++) {
                    int i = y * w + x;
                    if (valid[i]) continue;
                    int sr = 0, sg = 0, sb = 0, cnt = 0;
                    for (int d = 0; d < 8; d++) {
                        int nx = x + dx[d], ny = y + dy[d];
                        if (nx >= 0 && nx < w && ny >= 0 && ny < h) {
                            int ni = ny * w + nx;
                            if (valid[ni]) {
                                int no = ni * 4;
                                sb += bgra[no]; sg += bgra[no + 1]; sr += bgra[no + 2]; cnt++;
                            }
                        }
                    }
                    if (cnt > 0) {
                        int o = i * 4;
                        nextRgb[o] = (byte)(sb / cnt); nextRgb[o + 1] = (byte)(sg / cnt); nextRgb[o + 2] = (byte)(sr / cnt);
                        nextValid[i] = true; any = true;
                    }
                }
            }
            Array.Copy(nextRgb, bgra, bgra.Length);
            Array.Copy(nextValid, valid, valid.Length);
            if (!any) break;
        }
    }
}
'@

Add-Type -TypeDefinition $code -ReferencedAssemblies System.Drawing

$resolvedOut = [System.IO.Path]::GetFullPath($OutDir)
New-Item -ItemType Directory -Force -Path $resolvedOut | Out-Null

$cardsBytes = $null; $fillPcts = $null
$flowBytes  = $null; $seamH = 0.0; $seamV = 0.0
$accBytes   = $null

$pCards = Join-Path $resolvedOut "tex_anime_grass_cards.png"
$pFlow  = Join-Path $resolvedOut "tex_meadow_watercolor_flow.png"
$pAcc   = Join-Path $resolvedOut "tex_anime_reeds_flowers.png"

[AnimeGrassTextureGenerator]::BuildGrassCardsAtlas($pCards, [ref]$cardsBytes, [ref]$fillPcts)
[AnimeGrassTextureGenerator]::BuildWatercolorFlowMap($pFlow, $Biome, [ref]$flowBytes, [ref]$seamH, [ref]$seamV)
[AnimeGrassTextureGenerator]::BuildReedsAndFlowersCard($pAcc, [ref]$accBytes)

Write-Host ("[OK] Saved grass cards:     {0} (2x2 fill: {1:F1}% | {2:F1}% | {3:F1}% | {4:F1}%)" -f $pCards, $fillPcts[0], $fillPcts[1], $fillPcts[2], $fillPcts[3])
Write-Host ("[OK] Saved watercolor flow: {0} (biome={1}, SeamH={2:F2}, SeamV={3:F2})" -f $pFlow, $Biome, $seamH, $seamV)
Write-Host ("[OK] Saved reeds & flowers: {0}" -f $pAcc)

if (-not [string]::IsNullOrWhiteSpace($QaOut)) {
    $resolvedQa = [System.IO.Path]::GetFullPath($QaOut)
    $qaParent = Split-Path -Parent $resolvedQa
    if (-not [string]::IsNullOrWhiteSpace($qaParent)) {
        New-Item -ItemType Directory -Force -Path $qaParent | Out-Null
    }
    [AnimeGrassTextureGenerator]::BuildQaSheet($cardsBytes, $flowBytes, $accBytes, $Biome, $resolvedQa)
    Write-Host ("[OK] Saved QA anatomy map:  {0}" -f $resolvedQa)
}
