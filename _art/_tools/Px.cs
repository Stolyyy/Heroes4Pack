using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Windows.Media;
using System.Windows.Media.Imaging;

public static class Px
{
    public static int W, H;
    public static byte[] Buf; // BGRA

    public static void Load(string path)
    {
        using (var fs = File.OpenRead(path))
        {
            var dec = BitmapDecoder.Create(fs, BitmapCreateOptions.None, BitmapCacheOption.OnLoad);
            var conv = new FormatConvertedBitmap(dec.Frames[0], PixelFormats.Bgra32, null, 0);
            W = conv.PixelWidth; H = conv.PixelHeight;
            Buf = new byte[W * H * 4];
            conv.CopyPixels(Buf, W * 4, 0);
        }
    }

    static int Lum(int x, int y)
    {
        int i = (y * W + x) * 4;
        return (Buf[i] * 114 + Buf[i + 1] * 587 + Buf[i + 2] * 299) / 1000;
    }

    public static string Bbox(int thr)
    {
        int x0 = W, y0 = H, x1 = -1, y1 = -1;
        for (int y = 0; y < H; y++)
            for (int x = 0; x < W; x++)
                if (Lum(x, y) > thr) { if (x < x0) x0 = x; if (y < y0) y0 = y; if (x > x1) x1 = x; if (y > y1) y1 = y; }
        return x0 + "," + y0 + "," + x1 + "," + y1;
    }

    // edge profile along x (sum of |dI/dx|) and along y
    public static double[] EdgeProfile(bool alongX)
    {
        int n = alongX ? W : H;
        var p = new double[n];
        for (int y = 1; y < H; y++)
            for (int x = 1; x < W; x++)
            {
                int i = (y * W + x) * 4;
                int j = alongX ? i - 4 : i - W * 4;
                int d = Math.Abs(Buf[i] - Buf[j]) + Math.Abs(Buf[i + 1] - Buf[j + 1]) + Math.Abs(Buf[i + 2] - Buf[j + 2]);
                p[alongX ? x : y] += d;
            }
        return p;
    }

    // For a candidate period and offset, score = mean edge energy at grid lines / overall mean
    public static string FindGrid(bool alongX, double pMin, double pMax)
    {
        var p = EdgeProfile(alongX);
        double mean = p.Average();
        double best = 0, bp = 0, bo = 0;
        for (double per = pMin; per <= pMax; per += 0.02)
        {
            for (double off = 0; off < per; off += 0.25)
            {
                double s = 0; int c = 0;
                for (double g = off; g < p.Length - 1; g += per)
                {
                    int gi = (int)Math.Round(g);
                    if (gi <= 0 || gi >= p.Length) continue;
                    s += p[gi]; c++;
                }
                double sc = s / c / mean;
                if (sc > best) { best = sc; bp = per; bo = off; }
            }
        }
        return string.Format("period={0:F2} offset={1:F2} score={2:F2}", bp, bo, best);
    }

    // Sample each cell: median color of the inner region (trim margin fraction)
    public static int[,] Sample(double ox, double oy, double per, int cols, int rows, double margin)
    {
        var res = new int[cols, rows];
        for (int cy = 0; cy < rows; cy++)
            for (int cx = 0; cx < cols; cx++)
            {
                double xa = ox + cx * per, ya = oy + cy * per;
                int sx0 = (int)Math.Ceiling(xa + per * margin), sx1 = (int)Math.Floor(xa + per * (1 - margin));
                int sy0 = (int)Math.Ceiling(ya + per * margin), sy1 = (int)Math.Floor(ya + per * (1 - margin));
                var bs = new List<int>(); var gs = new List<int>(); var rs = new List<int>();
                for (int y = sy0; y <= sy1; y++)
                    for (int x = sx0; x <= sx1; x++)
                    {
                        if (x < 0 || y < 0 || x >= W || y >= H) continue;
                        int i = (y * W + x) * 4;
                        bs.Add(Buf[i]); gs.Add(Buf[i + 1]); rs.Add(Buf[i + 2]);
                    }
                if (bs.Count == 0) { res[cx, cy] = 0; continue; }
                bs.Sort(); gs.Sort(); rs.Sort();
                int m = bs.Count / 2;
                res[cx, cy] = (rs[m] << 16) | (gs[m] << 8) | bs[m];
            }
        return res;
    }

    // Uniform grid with separate cell width/height; median of each cell's inner region
    public static int[,] GridSample(double x0, double y0, double cw, double ch, int cols, int rows, double margin)
    {
        var res = new int[cols, rows];
        for (int cy = 0; cy < rows; cy++)
            for (int cx = 0; cx < cols; cx++)
            {
                double xa = x0 + cx * cw, ya = y0 + cy * ch;
                int sx0 = (int)Math.Ceiling(xa + cw * margin), sx1 = (int)Math.Floor(xa + cw * (1 - margin));
                int sy0 = (int)Math.Ceiling(ya + ch * margin), sy1 = (int)Math.Floor(ya + ch * (1 - margin));
                var bs = new List<int>(); var gs = new List<int>(); var rs = new List<int>();
                for (int y = sy0; y <= sy1; y++)
                    for (int x = sx0; x <= sx1; x++)
                    {
                        if (x < 0 || y < 0 || x >= W || y >= H) continue;
                        int i = (y * W + x) * 4;
                        bs.Add(Buf[i]); gs.Add(Buf[i + 1]); rs.Add(Buf[i + 2]);
                    }
                if (bs.Count == 0) { res[cx, cy] = 0; continue; }
                bs.Sort(); gs.Sort(); rs.Sort();
                int m = bs.Count / 2;
                res[cx, cy] = (rs[m] << 16) | (gs[m] << 8) | bs[m];
            }
        return res;
    }

    public static void SavePng(int[,] px, bool[,] alpha, string path, int scale)
    {
        int cols = px.GetLength(0), rows = px.GetLength(1);
        int w = cols * scale, h = rows * scale;
        var b = new byte[w * h * 4];
        for (int y = 0; y < h; y++)
            for (int x = 0; x < w; x++)
            {
                int c = px[x / scale, y / scale];
                bool a = alpha == null || alpha[x / scale, y / scale];
                int i = (y * w + x) * 4;
                b[i] = (byte)(c & 255); b[i + 1] = (byte)((c >> 8) & 255); b[i + 2] = (byte)((c >> 16) & 255); b[i + 3] = (byte)(a ? 255 : 0);
            }
        var bmp = BitmapSource.Create(w, h, 96, 96, PixelFormats.Bgra32, null, b, w * 4);
        var enc = new PngBitmapEncoder();
        enc.Frames.Add(BitmapFrame.Create(bmp));
        using (var fs = File.Create(path)) enc.Save(fs);
    }

    static int R(int c) { return (c >> 16) & 255; }
    static int G(int c) { return (c >> 8) & 255; }
    static int B(int c) { return c & 255; }
    static double Dist(int a, int b)
    {
        // weighted RGB distance
        double dr = R(a) - R(b), dg = G(a) - G(b), db = B(a) - B(b);
        return 2 * dr * dr + 4 * dg * dg + 3 * db * db;
    }

    // For images with a real alpha channel: paint transparent pixels with a key color, return the opaque bbox
    public static string KeyAlpha(int key)
    {
        int x0 = W, y0 = H, x1 = -1, y1 = -1;
        for (int y = 0; y < H; y++)
            for (int x = 0; x < W; x++)
            {
                int i = (y * W + x) * 4;
                if (Buf[i + 3] < 128) { Buf[i] = (byte)(key & 255); Buf[i + 1] = (byte)((key >> 8) & 255); Buf[i + 2] = (byte)((key >> 16) & 255); Buf[i + 3] = 255; }
                else { if (x < x0) x0 = x; if (y < y0) y0 = y; if (x > x1) x1 = x; if (y > y1) y1 = y; }
            }
        return x0 + "," + y0 + "," + x1 + "," + y1;
    }

    // Cells whose sampled color is near the key are background
    public static bool[,] OpaqueKey(int[,] px, int key, int tol)
    {
        int cols = px.GetLength(0), rows = px.GetLength(1);
        var op = new bool[cols, rows];
        for (int y = 0; y < rows; y++)
            for (int x = 0; x < cols; x++)
            {
                int c = px[x, y];
                op[x, y] = Math.Abs(R(c) - R(key)) + Math.Abs(G(c) - G(key)) + Math.Abs(B(c) - B(key)) > tol;
            }
        return op;
    }

    // Bounding box of pixels darker than thr (for white backgrounds)
    public static string BboxDark(int thr)
    {
        int x0 = W, y0 = H, x1 = -1, y1 = -1;
        for (int y = 0; y < H; y++)
            for (int x = 0; x < W; x++)
                if (Lum(x, y) < thr) { if (x < x0) x0 = x; if (y < y0) y0 = y; if (x > x1) x1 = x; if (y > y1) y1 = y; }
        return x0 + "," + y0 + "," + x1 + "," + y1;
    }

    // Background flood fill for a WHITE background: inverts colors and reuses Opaque
    public static bool[,] OpaqueLight(int[,] px, int maxSum)
    {
        int cols = px.GetLength(0), rows = px.GetLength(1);
        var inv = new int[cols, rows];
        for (int y = 0; y < rows; y++) for (int x = 0; x < cols; x++) inv[x, y] = px[x, y] ^ 0xFFFFFF;
        return Opaque(inv, maxSum);
    }

    // Same as Opaque, but cells inside the wall rectangle are never background
    public static bool[,] OpaqueWall(int[,] px, int maxSum, int wx0, int wy0, int wx1, int wy1)
    {
        int cols = px.GetLength(0), rows = px.GetLength(1);
        var tmp = (int[,])px.Clone();
        for (int y = wy0; y <= wy1; y++) for (int x = wx0; x <= wx1; x++) tmp[x, y] = 0xFFFFFF;
        return Opaque(tmp, maxSum);
    }

    // Flood-fill background from the border over near-black cells
    public static bool[,] Opaque(int[,] px, int maxSum)
    {
        int cols = px.GetLength(0), rows = px.GetLength(1);
        var bg = new bool[cols, rows];
        var q = new Queue<int[]>();
        Func<int, int, bool> dark = (x, y) => R(px[x, y]) + G(px[x, y]) + B(px[x, y]) <= maxSum;
        for (int x = 0; x < cols; x++) { q.Enqueue(new[] { x, 0 }); q.Enqueue(new[] { x, rows - 1 }); }
        for (int y = 0; y < rows; y++) { q.Enqueue(new[] { 0, y }); q.Enqueue(new[] { cols - 1, y }); }
        while (q.Count > 0)
        {
            var p = q.Dequeue(); int x = p[0], y = p[1];
            if (x < 0 || y < 0 || x >= cols || y >= rows || bg[x, y] || !dark(x, y)) continue;
            bg[x, y] = true;
            q.Enqueue(new[] { x + 1, y }); q.Enqueue(new[] { x - 1, y }); q.Enqueue(new[] { x, y + 1 }); q.Enqueue(new[] { x, y - 1 });
        }
        var op = new bool[cols, rows];
        for (int y = 0; y < rows; y++) for (int x = 0; x < cols; x++) op[x, y] = !bg[x, y];
        return op;
    }

    // k-means quantization over opaque cells; returns palette-mapped grid
    public static int[,] Quantize(int[,] px, bool[,] op, int k, out int[] palette)
    {
        int cols = px.GetLength(0), rows = px.GetLength(1);
        var pts = new List<int>();
        for (int y = 0; y < rows; y++) for (int x = 0; x < cols; x++) if (op[x, y]) pts.Add(px[x, y]);
        // init: farthest-point seeding
        var cent = new List<double[]>();
        int first = pts.OrderBy(c => R(c) + G(c) + B(c)).ElementAt(pts.Count / 2);
        cent.Add(new double[] { R(first), G(first), B(first) });
        while (cent.Count < k)
        {
            int bestC = 0; double bestD = -1;
            foreach (var c in pts)
            {
                double dmin = double.MaxValue;
                foreach (var m in cent) { double d = 2 * Math.Pow(R(c) - m[0], 2) + 4 * Math.Pow(G(c) - m[1], 2) + 3 * Math.Pow(B(c) - m[2], 2); if (d < dmin) dmin = d; }
                if (dmin > bestD) { bestD = dmin; bestC = c; }
            }
            cent.Add(new double[] { R(bestC), G(bestC), B(bestC) });
        }
        var assign = new int[pts.Count];
        for (int it = 0; it < 50; it++)
        {
            for (int i = 0; i < pts.Count; i++)
            {
                int c = pts[i]; double dmin = double.MaxValue; int bi = 0;
                for (int j = 0; j < cent.Count; j++) { var m = cent[j]; double d = 2 * Math.Pow(R(c) - m[0], 2) + 4 * Math.Pow(G(c) - m[1], 2) + 3 * Math.Pow(B(c) - m[2], 2); if (d < dmin) { dmin = d; bi = j; } }
                assign[i] = bi;
            }
            for (int j = 0; j < cent.Count; j++)
            {
                double sr = 0, sg = 0, sb = 0; int n = 0;
                for (int i = 0; i < pts.Count; i++) if (assign[i] == j) { sr += R(pts[i]); sg += G(pts[i]); sb += B(pts[i]); n++; }
                if (n > 0) cent[j] = new double[] { sr / n, sg / n, sb / n };
            }
        }
        palette = cent.Select(m => ((int)Math.Round(m[0]) << 16) | ((int)Math.Round(m[1]) << 8) | (int)Math.Round(m[2])).Distinct().ToArray();
        var outp = new int[cols, rows];
        for (int y = 0; y < rows; y++)
            for (int x = 0; x < cols; x++)
            {
                if (!op[x, y]) { outp[x, y] = 0; continue; }
                int c = px[x, y]; double dmin = double.MaxValue; int bc = 0;
                foreach (var pc in palette) { double d = Dist(c, pc); if (d < dmin) { dmin = d; bc = pc; } }
                outp[x, y] = bc;
            }
        return outp;
    }

    // Merge palette colors closer than tol (sum of abs channel diffs) into the more frequent one
    public static int[,] MergeClose(int[,] q, bool[,] op, int tol)
    {
        int cols = q.GetLength(0), rows = q.GetLength(1);
        var freq = new Dictionary<int, int>();
        for (int y = 0; y < rows; y++) for (int x = 0; x < cols; x++) if (op[x, y]) { int c = q[x, y]; freq[c] = freq.ContainsKey(c) ? freq[c] + 1 : 1; }
        var order = freq.OrderByDescending(kv => kv.Value).Select(kv => kv.Key).ToList();
        var map = new Dictionary<int, int>();
        var kept = new List<int>();
        foreach (var c in order)
        {
            int target = c;
            foreach (var k in kept)
                if (Math.Abs(R(c) - R(k)) + Math.Abs(G(c) - G(k)) + Math.Abs(B(c) - B(k)) <= tol) { target = k; break; }
            if (target == c) kept.Add(c);
            map[c] = target;
        }
        var outp = (int[,])q.Clone();
        for (int y = 0; y < rows; y++) for (int x = 0; x < cols; x++) if (op[x, y]) outp[x, y] = map[q[x, y]];
        return outp;
    }

    public static string Dump(int[,] px)
    {
        var sb = new StringBuilder();
        for (int y = 0; y < px.GetLength(1); y++)
        {
            for (int x = 0; x < px.GetLength(0); x++) sb.Append(px[x, y].ToString("X6")).Append(' ');
            sb.AppendLine();
        }
        return sb.ToString();
    }
}
