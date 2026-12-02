using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Windows.Media;
using System.Windows.Media.Imaging;

// Restyle a sprite toward the Smash Heroes look: flat clusters, few shades, hue-shifted ramps, shared palette.
public static class Restyle
{
    static int R(int c) { return (c >> 16) & 255; }
    static int G(int c) { return (c >> 8) & 255; }
    static int B(int c) { return c & 255; }
    static int Rgb(int r, int g, int b) { return (Clamp(r) << 16) | (Clamp(g) << 8) | Clamp(b); }
    static int Clamp(int v) { return v < 0 ? 0 : v > 255 ? 255 : v; }
    public static int D(int a, int b) { return Math.Abs(R(a) - R(b)) + Math.Abs(G(a) - G(b)) + Math.Abs(B(a) - B(b)); }
    static double Lum(int c) { return (0.299 * R(c) + 0.587 * G(c) + 0.114 * B(c)) / 255.0; }

    public static int W, H;

    public static int[,] Load(string path, out bool[,] op)
    {
        using (var fs = File.OpenRead(path))
        {
            var dec = BitmapDecoder.Create(fs, BitmapCreateOptions.None, BitmapCacheOption.OnLoad);
            var conv = new FormatConvertedBitmap(dec.Frames[0], PixelFormats.Bgra32, null, 0);
            W = conv.PixelWidth; H = conv.PixelHeight;
            var buf = new byte[W * H * 4];
            conv.CopyPixels(buf, W * 4, 0);
            var px = new int[W, H]; op = new bool[W, H];
            for (int y = 0; y < H; y++)
                for (int x = 0; x < W; x++)
                {
                    int i = (y * W + x) * 4;
                    op[x, y] = buf[i + 3] >= 128;
                    px[x, y] = (buf[i + 2] << 16) | (buf[i + 1] << 8) | buf[i];
                }
            return px;
        }
    }

    // Replace lonely pixels (<=maxSame matching neighbours) with the dominant similar neighbour colour.
    public static int[,] Denoise(int[,] px, bool[,] op, int tol, int maxSame, int minDom)
    {
        int w = px.GetLength(0), h = px.GetLength(1);
        var outp = (int[,])px.Clone();
        for (int y = 0; y < h; y++)
            for (int x = 0; x < w; x++)
            {
                if (!op[x, y]) continue;
                int c = px[x, y]; int same = 0;
                var cnt = new Dictionary<int, int>();
                for (int dy = -1; dy <= 1; dy++)
                    for (int dx = -1; dx <= 1; dx++)
                    {
                        if (dx == 0 && dy == 0) continue;
                        int nx = x + dx, ny = y + dy;
                        if (nx < 0 || ny < 0 || nx >= w || ny >= h || !op[nx, ny]) continue;
                        int n = px[nx, ny];
                        if (n == c) { same++; continue; }
                        cnt[n] = cnt.ContainsKey(n) ? cnt[n] + 1 : 1;
                    }
                if (same > maxSame || cnt.Count == 0) continue;
                int best = -1, bc = 0;
                foreach (var kv in cnt)
                    if (kv.Value > bc || (kv.Value == bc && D(kv.Key, c) < D(best, c))) { best = kv.Key; bc = kv.Value; }
                if (bc >= minDom && D(best, c) <= tol) outp[x, y] = best;
            }
        return outp;
    }

    // k-means palette reduction (farthest-point seeding keeps small accents like eyes)
    public static int[,] Reduce(int[,] px, bool[,] op, int k)
    {
        int w = px.GetLength(0), h = px.GetLength(1);
        var pts = new List<int>();
        for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) if (op[x, y]) pts.Add(px[x, y]);
        var cent = new List<double[]>();
        // seed with the most frequent colour
        int first = pts.GroupBy(c => c).OrderByDescending(g => g.Count()).First().Key;
        cent.Add(new double[] { R(first), G(first), B(first) });
        Func<int, double[], double> dist = (c, m) => 2 * Math.Pow(R(c) - m[0], 2) + 4 * Math.Pow(G(c) - m[1], 2) + 3 * Math.Pow(B(c) - m[2], 2);
        while (cent.Count < k)
        {
            int bestC = 0; double bestD = -1;
            foreach (var c in pts.Distinct())
            {
                double dmin = cent.Min(m => dist(c, m));
                // weight by frequency^0.5 so single noisy pixels do not grab seeds over real regions
                double score = dmin * Math.Sqrt(pts.Count(p => p == c));
                if (score > bestD) { bestD = score; bestC = c; }
            }
            cent.Add(new double[] { R(bestC), G(bestC), B(bestC) });
        }
        var assign = new int[pts.Count];
        for (int it = 0; it < 40; it++)
        {
            for (int i = 0; i < pts.Count; i++)
            {
                double dm = double.MaxValue; int bi = 0;
                for (int j = 0; j < cent.Count; j++) { double d = dist(pts[i], cent[j]); if (d < dm) { dm = d; bi = j; } }
                assign[i] = bi;
            }
            for (int j = 0; j < cent.Count; j++)
            {
                double sr = 0, sg = 0, sb = 0; int n = 0;
                for (int i = 0; i < pts.Count; i++) if (assign[i] == j) { sr += R(pts[i]); sg += G(pts[i]); sb += B(pts[i]); n++; }
                if (n > 0) cent[j] = new double[] { sr / n, sg / n, sb / n };
            }
        }
        var pal = cent.Select(m => Rgb((int)Math.Round(m[0]), (int)Math.Round(m[1]), (int)Math.Round(m[2]))).ToArray();
        var outp = (int[,])px.Clone();
        for (int y = 0; y < h; y++)
            for (int x = 0; x < w; x++)
            {
                if (!op[x, y]) continue;
                int c = px[x, y]; double dm = double.MaxValue; int bc = 0;
                foreach (var p in pal) { double d = dist(c, new double[] { R(p), G(p), B(p) }); if (d < dm) { dm = d; bc = p; } }
                outp[x, y] = bc;
            }
        return outp;
    }

    // ---- colour styling ----
    static void ToHsl(int c, out double hh, out double s, out double l)
    {
        double r = R(c) / 255.0, g = G(c) / 255.0, b = B(c) / 255.0;
        double mx = Math.Max(r, Math.Max(g, b)), mn = Math.Min(r, Math.Min(g, b));
        l = (mx + mn) / 2; double d = mx - mn;
        if (d < 1e-6) { hh = 0; s = 0; return; }
        s = l > 0.5 ? d / (2 - mx - mn) : d / (mx + mn);
        if (mx == r) hh = ((g - b) / d + (g < b ? 6 : 0)) * 60;
        else if (mx == g) hh = ((b - r) / d + 2) * 60;
        else hh = ((r - g) / d + 4) * 60;
    }
    static int FromHsl(double hh, double s, double l)
    {
        hh = ((hh % 360) + 360) % 360; s = Math.Max(0, Math.Min(1, s)); l = Math.Max(0, Math.Min(1, l));
        double c = (1 - Math.Abs(2 * l - 1)) * s, xx = c * (1 - Math.Abs((hh / 60) % 2 - 1)), m = l - c / 2;
        double r = 0, g = 0, b = 0;
        if (hh < 60) { r = c; g = xx; } else if (hh < 120) { r = xx; g = c; } else if (hh < 180) { g = c; b = xx; }
        else if (hh < 240) { g = xx; b = c; } else if (hh < 300) { r = xx; b = c; } else { r = c; b = xx; }
        return Rgb((int)Math.Round((r + m) * 255), (int)Math.Round((g + m) * 255), (int)Math.Round((b + m) * 255));
    }
    static double TowardHue(double h, double target, double amount)
    {
        double diff = ((target - h + 540) % 360) - 180;
        double step = Math.Sign(diff) * Math.Min(Math.Abs(diff), amount);
        return h + step;
    }

    // Hue-shift: darks drift toward violet, lights toward warm yellow; nudge saturation of mids up a little.
    public static int Stylize(int c)
    {
        double h, s, l; ToHsl(c, out h, out s, out l);
        if (s < 0.08) return c; // keep neutrals (handled by snapping)
        if (l < 0.45) { double t = (0.45 - l) / 0.45; h = TowardHue(h, 265, 14 * t); s = Math.Min(1, s * (1 + 0.15 * t)); }
        else if (l > 0.6) { double t = (l - 0.6) / 0.4; h = TowardHue(h, 50, 10 * t); }
        return FromHsl(h, s, l);
    }

    // Snap each palette colour to the nearest shared Smash Heroes colour when it is close enough.
    public static int[] RefPalette = new int[] {
        // reds
        0x5F192C, 0x912431, 0xDA3030, 0xDA4545,
        // skin
        0xB85843, 0xD89377, 0xF1C2A0, 0xF6D5A7, 0xE6B48B,
        // whites / greys
        0xFFFFFF, 0xF5F5F3, 0xE0E0E0, 0xD2D2D3, 0xC4C4C4, 0xA8A8A8, 0x979797, 0x7A797E, 0x484848,
        // blacks
        0x060505, 0x201C1D, 0x191E24,
        // browns / oranges
        0x712700, 0x863800, 0x914700, 0xA65609, 0xD77C30, 0xB68E51,
        // greens / olives
        0x262913, 0x3E4031, 0x444829, 0x666A4B, 0x717A3A, 0x8B9850, 0xA8B087,
        0x0C4B0C, 0x006600, 0x009E10, 0x45AD16,
        // blues / purples
        0x14218B, 0x1C2CA6, 0x1950A4, 0x3C1363, 0x551E81, 0x7E34B1,
        // accents
        0xC03B29, 0xDF5442, 0xD68828, 0xEDB54B, 0xF98A3F, 0xFFF37C, 0xA6BCC3, 0xE1E5E4
    };

    public static int[,] Recolor(int[,] px, bool[,] op, int snapTol, out string log)
    {
        int w = px.GetLength(0), h = px.GetLength(1);
        var colors = new HashSet<int>();
        for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) if (op[x, y]) colors.Add(px[x, y]);
        var map = new Dictionary<int, int>();
        var sb = new System.Text.StringBuilder();
        foreach (var c in colors)
        {
            int best = -1, bd = int.MaxValue;
            foreach (var r in RefPalette) { int d = D(c, r); if (d < bd) { bd = d; best = r; } }
            int t = bd <= snapTol ? best : Stylize(c);
            map[c] = t;
            sb.Append(c.ToString("X6")).Append(bd <= snapTol ? "=>" : "->").Append(t.ToString("X6")).Append(' ');
        }
        log = sb.ToString();
        var outp = (int[,])px.Clone();
        for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) if (op[x, y]) outp[x, y] = map[px[x, y]];
        return outp;
    }

    // ---- material-based re-shading ----
    // spec: "name[!]:src,src@lvl,...=ramp0,ramp1,...;..."  ('!' = no smoothing, for tiny details like eyes)
    // islands: "a>b:maxSize,..." small blobs of material a mostly surrounded by b become b (darkest or lightest level)
    public static string LastLog = "";
    public static bool Rim = false;
    public static int[,] ApplySpec(int[,] px, bool[,] op, string spec, string islands, int smoothPasses)
    {
        int w = px.GetLength(0), h = px.GetLength(1);
        var names = new List<string>(); var ramps = new List<int[]>(); var noSmooth = new List<bool>();
        var colorMat = new Dictionary<int, int>(); var colorLvl = new Dictionary<int, int>();
        var log = new System.Text.StringBuilder();
        // pixel counts per colour
        var cnt = new Dictionary<int, int>();
        for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) if (op[x, y]) { int c = px[x, y]; cnt[c] = cnt.ContainsKey(c) ? cnt[c] + 1 : 1; }
        foreach (var part in spec.Split(new[] { ';' }, StringSplitOptions.RemoveEmptyEntries))
        {
            var p = part.Trim(); int colon = p.IndexOf(':'), eq = p.IndexOf('=');
            string name = p.Substring(0, colon); bool ns = name.EndsWith("!"); if (ns) name = name.TrimEnd('!');
            var ramp = p.Substring(eq + 1).Split(',').Select(s => Convert.ToInt32(s.Trim(), 16)).ToArray();
            int mi = names.Count; names.Add(name); ramps.Add(ramp); noSmooth.Add(ns);
            var srcs = new List<int>(); var fixedLvl = new Dictionary<int, int>();
            foreach (var s in p.Substring(colon + 1, eq - colon - 1).Split(','))
            {
                var t = s.Trim(); int at = t.IndexOf('@');
                int c = Convert.ToInt32(at >= 0 ? t.Substring(0, at) : t, 16);
                srcs.Add(c); if (at >= 0) fixedLvl[c] = int.Parse(t.Substring(at + 1));
                colorMat[c] = mi;
            }
            // automatic levels: sort by luminance, split by cumulative pixel count into ramp.Length bands
            var auto = srcs.Where(c => !fixedLvl.ContainsKey(c)).OrderBy(c => Lum(c)).ToList();
            double total = auto.Sum(c => cnt.ContainsKey(c) ? cnt[c] : 0), acc = 0;
            foreach (var c in auto)
            {
                double n = cnt.ContainsKey(c) ? cnt[c] : 0;
                double mid = total > 0 ? (acc + n / 2) / total : 0.5; acc += n;
                colorLvl[c] = Math.Min(ramp.Length - 1, (int)(mid * ramp.Length));
            }
            foreach (var kv in fixedLvl) colorLvl[kv.Key] = kv.Value;
            log.Append(name).Append('[');
            foreach (var c in srcs) log.Append(c.ToString("X6")).Append("@").Append(colorLvl[c]).Append(' ');
            log.Append("] ");
        }
        var mat = new int[w, h]; var lvl = new int[w, h];
        for (int y = 0; y < h; y++)
            for (int x = 0; x < w; x++)
            {
                if (!op[x, y]) { mat[x, y] = -1; continue; }
                int c = px[x, y];
                if (!colorMat.ContainsKey(c)) { log.Append("UNMAPPED ").Append(c.ToString("X6")).Append(' '); colorMat[c] = 0; colorLvl[c] = 0; }
                mat[x, y] = colorMat[c]; lvl[x, y] = colorLvl[c];
            }
        // islands
        if (!string.IsNullOrWhiteSpace(islands))
            foreach (var rule in islands.Split(','))
            {
                var r = rule.Trim(); int gt = r.IndexOf('>'), co = r.IndexOf(':');
                int a = names.IndexOf(r.Substring(0, gt)), b = names.IndexOf(r.Substring(gt + 1, co - gt - 1)); int max = int.Parse(r.Substring(co + 1));
                var seen = new bool[w, h];
                for (int y = 0; y < h; y++)
                    for (int x = 0; x < w; x++)
                    {
                        if (seen[x, y] || mat[x, y] != a) continue;
                        var comp = new List<int[]>(); var q = new Queue<int[]>(); q.Enqueue(new[] { x, y }); seen[x, y] = true;
                        int nb = 0, nbB = 0; double lumSum = 0;
                        while (q.Count > 0)
                        {
                            var cur = q.Dequeue(); comp.Add(cur); lumSum += Lum(px[cur[0], cur[1]]);
                            foreach (var d in new[] { new[] { 1, 0 }, new[] { -1, 0 }, new[] { 0, 1 }, new[] { 0, -1 } })
                            {
                                int nx = cur[0] + d[0], ny = cur[1] + d[1];
                                if (nx < 0 || ny < 0 || nx >= w || ny >= h) { nb++; continue; }
                                if (mat[nx, ny] == a) { if (!seen[nx, ny]) { seen[nx, ny] = true; q.Enqueue(new[] { nx, ny }); } }
                                else { nb++; if (mat[nx, ny] == b) nbB++; }
                            }
                        }
                        if (comp.Count <= max && nb > 0 && nbB >= 0.7 * nb)
                        {
                            // compare with surrounding b luminance
                            double bl = 0; int bn = 0;
                            foreach (var cc in comp)
                                foreach (var d in new[] { new[] { 1, 0 }, new[] { -1, 0 }, new[] { 0, 1 }, new[] { 0, -1 } })
                                { int nx = cc[0] + d[0], ny = cc[1] + d[1]; if (nx >= 0 && ny >= 0 && nx < w && ny < h && mat[nx, ny] == b) { bl += Lum(px[nx, ny]); bn++; } }
                            bool darker = lumSum / comp.Count < bl / Math.Max(1, bn);
                            foreach (var cc in comp) { mat[cc[0], cc[1]] = b; lvl[cc[0], cc[1]] = darker ? 0 : ramps[b].Length - 1; }
                        }
                    }
            }
        // smoothing: median of levels over same-material 3x3 neighbourhood
        for (int pass = 0; pass < smoothPasses; pass++)
        {
            var nl = (int[,])lvl.Clone();
            for (int y = 0; y < h; y++)
                for (int x = 0; x < w; x++)
                {
                    int m = mat[x, y]; if (m < 0 || noSmooth[m]) continue;
                    var vals = new List<int>();
                    for (int dy = -1; dy <= 1; dy++) for (int dx = -1; dx <= 1; dx++)
                    { int nx = x + dx, ny = y + dy; if (nx >= 0 && ny >= 0 && nx < w && ny < h && mat[nx, ny] == m) vals.Add(lvl[nx, ny]); }
                    if (vals.Count < 4) continue; // keep thin features
                    vals.Sort(); int med = vals[vals.Count / 2];
                    // only flatten one-step noise; deliberate strong contrasts (gaps, seams) survive
                    if (Math.Abs(med - lvl[x, y]) == 1) nl[x, y] = med;
                }
            lvl = nl;
        }
        // top-down light like the Smash icons: silhouette top edge one step lighter, bottom edge one step darker
        if (Rim)
        {
            var nl = (int[,])lvl.Clone();
            for (int y = 0; y < h; y++)
                for (int x = 0; x < w; x++)
                {
                    int m = mat[x, y]; if (m < 0 || noSmooth[m]) continue;
                    bool openAbove = y == 0 || mat[x, y - 1] < 0, openBelow = y == h - 1 || mat[x, y + 1] < 0;
                    if (openBelow && !openAbove) nl[x, y] = Math.Max(0, lvl[x, y] - 1);
                    else if (openAbove && !openBelow) nl[x, y] = Math.Min(ramps[m].Length - 1, lvl[x, y] + 1);
                }
            lvl = nl;
        }
        var outp = new int[w, h];
        for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) if (mat[x, y] >= 0) outp[x, y] = ramps[mat[x, y]][lvl[x, y]];
        LastLog = log.ToString();
        return outp;
    }

    public static int CountColors(int[,] px, bool[,] op)
    {
        var s = new HashSet<int>();
        for (int y = 0; y < px.GetLength(1); y++) for (int x = 0; x < px.GetLength(0); x++) if (op[x, y]) s.Add(px[x, y]);
        return s.Count;
    }
}
