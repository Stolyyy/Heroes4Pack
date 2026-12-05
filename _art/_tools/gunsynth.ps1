param([string]$OutDir)
# Synthesises gunshot / flintlock / bone-rattle candidates as 44.1 kHz mono WAVs (no external tools needed).
$code = @'
using System;
using System.IO;

public static class GunSynth {
    public const int SR = 44100;
    static Random R = new Random(7);

    static float N() { return (float)(R.NextDouble() * 2 - 1); }

    // ---------- filters
    public static void LowPass(float[] x, double fc) {
        double a = 1 - Math.Exp(-2 * Math.PI * fc / SR), y = 0;
        for (int i = 0; i < x.Length; i++) { y += a * (x[i] - y); x[i] = (float)y; }
    }
    public static void HighPass(float[] x, double fc) {
        double a = 1 - Math.Exp(-2 * Math.PI * fc / SR), y = 0;
        for (int i = 0; i < x.Length; i++) { y += a * (x[i] - y); x[i] = (float)(x[i] - y); }
    }
    // RBJ band-pass (constant peak gain)
    public static float[] BandPass(float[] x, double f, double q) {
        double w = 2 * Math.PI * f / SR, al = Math.Sin(w) / (2 * q), c = Math.Cos(w);
        double b0 = al, b2 = -al, a0 = 1 + al, a1 = -2 * c, a2 = 1 - al;
        b0 /= a0; b2 /= a0; a1 /= a0; a2 /= a0;
        float[] y = new float[x.Length];
        double x1 = 0, x2 = 0, y1 = 0, y2 = 0;
        for (int i = 0; i < x.Length; i++) {
            double v = b0 * x[i] + b2 * x2 - a1 * y1 - a2 * y2;
            x2 = x1; x1 = x[i]; y2 = y1; y1 = v; y[i] = (float)v;
        }
        return y;
    }

    // ---------- pieces
    /** A gunshot: supersonic crack, the powder blast's body, and a low thump that drops in pitch. */
    public static float[] Shot(double len, double crack, double bodyTau, double bodyLp, double thump, double thumpTau, double f0, double f1) {
        int n = (int)(len * SR);
        float[] c = new float[n], b = new float[n], t = new float[n];
        for (int i = 0; i < n; i++) {
            double s = (double)i / SR;
            c[i] = (float)(N() * Math.Exp(-s / 0.0035));
            double att = Math.Min(1, s / 0.0012);
            b[i] = (float)(N() * att * Math.Exp(-s / bodyTau));
        }
        HighPass(c, 1800);
        LowPass(b, bodyLp); LowPass(b, bodyLp * 1.5);
        double ph = 0;
        for (int i = 0; i < n; i++) {
            double s = (double)i / SR;
            double f = f1 + (f0 - f1) * Math.Exp(-s / 0.03);
            ph += 2 * Math.PI * f / SR;
            t[i] = (float)(Math.Sin(ph) * Math.Exp(-s / thumpTau) * Math.Min(1, s / 0.0015));
        }
        float[] o = new float[n];
        for (int i = 0; i < n; i++) o[i] = (float)(crack * c[i] + 1.6 * b[i] + thump * t[i]);
        return o;
    }

    /** The flint strike: the hammer's snap, the frizzen's ping, and the pan flash hissing up. */
    public static float[] FlintStrike(double flash) {
        int n = (int)(0.09 * SR);
        float[] snap = new float[n], hiss = new float[n];
        for (int i = 0; i < n; i++) {
            double s = (double)i / SR;
            double e1 = Math.Exp(-s / 0.004), e2 = s > 0.006 ? Math.Exp(-(s - 0.006) / 0.003) : 0;
            snap[i] = (float)(N() * (e1 + 0.7 * e2));
            double h = s < 0.015 ? 0 : Math.Min(1, (s - 0.015) / 0.06);
            hiss[i] = (float)(N() * h * h);
        }
        float[] ping = BandPass(snap, 3600, 9), ping2 = BandPass(snap, 5200, 12);
        float[] fz = BandPass(hiss, 4500, 0.8);
        float[] o = new float[n];
        for (int i = 0; i < n; i++) o[i] = (float)(2.2 * ping[i] + 1.4 * ping2[i] + 0.25 * snap[i] + flash * 1.6 * fz[i]);
        return o;
    }

    /** One bone clack: two hollow resonances (dry bone / wood) knocked by a tiny impulse. */
    static float[] Clack(double gain) {
        int n = (int)(0.05 * SR);
        float[] ex = new float[n];
        for (int i = 0; i < 60; i++) ex[i] = (float)(N() * (1 - i / 60.0));
        double fa = 700 + R.NextDouble() * 700, fb = 1700 + R.NextDouble() * 1600, fc = 3800 + R.NextDouble() * 1500;
        float[] a = BandPass(ex, fa, 14), b = BandPass(ex, fb, 18), c = BandPass(ex, fc, 10);
        float[] o = new float[n];
        for (int i = 0; i < n; i++) {
            double s = (double)i / SR;
            o[i] = (float)(gain * (5 * a[i] * Math.Exp(-s / 0.012) + 4 * b[i] * Math.Exp(-s / 0.008) + 1.5 * c[i] * Math.Exp(-s / 0.004) + 0.3 * ex[i]));
        }
        return o;
    }

    /** A skeleton rattle: a burst of clacks that tumbles and slows, getting quieter. */
    public static float[] Rattle(int count, double gapMin, double gapMax, double decay, double slow) {
        float[] o = new float[(int)(0.8 * SR)];
        double t = 0, g = 1, gap = gapMin;
        for (int k = 0; k < count; k++) {
            int at = (int)(t * SR);
            float[] c = Clack(g * (0.75 + 0.5 * R.NextDouble()));
            if (R.NextDouble() < 0.35) { // two bones hitting at once
                float[] c2 = Clack(g * 0.6);
                int off = (int)(0.002 * SR + R.NextDouble() * 0.004 * SR);
                Mix(c, c2, off, 1);
            }
            Mix(o, c, at, 1);
            g *= decay;
            gap = gapMin + (gapMax - gapMin) * R.NextDouble();
            t += gap * Math.Pow(slow, k);
        }
        return o;
    }

    // ---------- mixing
    public static void Mix(float[] into, float[] x, int at, double gain) {
        for (int i = 0; i < x.Length && at + i < into.Length; i++) if (at + i >= 0) into[at + i] += (float)(gain * x[i]);
    }
    public static float[] Empty(double sec) { return new float[(int)(sec * SR)]; }
    public static int At(double sec) { return (int)(sec * SR); }

    /** A small room: a few combs and all-passes, mixed in under the dry sound. */
    public static void Room(float[] x, double wet, double fb) {
        int[] cl = { 1116, 1188, 1277, 1356 }; int[] al = { 556, 441 };
        float[] w = new float[x.Length];
        foreach (int L in cl) {
            float[] buf = new float[L]; int p = 0; double lp = 0;
            for (int i = 0; i < x.Length; i++) {
                double y = buf[p]; lp = 0.6 * y + 0.4 * lp;
                buf[p] = (float)(x[i] + fb * lp); p = (p + 1) % L; w[i] += (float)(y / cl.Length);
            }
        }
        foreach (int L in al) {
            float[] buf = new float[L]; int p = 0;
            for (int i = 0; i < w.Length; i++) {
                double b = buf[p]; double y = -0.5 * w[i] + b; buf[p] = (float)(w[i] + 0.5 * b); p = (p + 1) % L; w[i] = (float)y;
            }
        }
        for (int i = 0; i < x.Length; i++) x[i] += (float)(wet * w[i]);
    }

    /** Soft-clips for punch, fades the tail out, and normalises to just under full scale. */
    public static void Finish(float[] x, double drive) {
        double t = Math.Tanh(drive);
        for (int i = 0; i < x.Length; i++) x[i] = (float)(Math.Tanh(drive * x[i]) / t);
        int fade = (int)(0.06 * SR);
        for (int i = 0; i < fade && i < x.Length; i++) x[x.Length - 1 - i] *= (float)i / fade;
        float m = 1e-6f; foreach (float v in x) m = Math.Max(m, Math.Abs(v));
        for (int i = 0; i < x.Length; i++) x[i] *= 0.93f / m;
    }

    public static void Wav(string path, float[] x) {
        using (var w = new BinaryWriter(File.Create(path))) {
            int bytes = x.Length * 2;
            w.Write("RIFF".ToCharArray()); w.Write(36 + bytes); w.Write("WAVE".ToCharArray());
            w.Write("fmt ".ToCharArray()); w.Write(16); w.Write((short)1); w.Write((short)1);
            w.Write(SR); w.Write(SR * 2); w.Write((short)2); w.Write((short)16);
            w.Write("data".ToCharArray()); w.Write(bytes);
            foreach (float v in x) w.Write((short)Math.Max(-32767, Math.Min(32767, v * 32767)));
        }
    }
}
'@
if (-not ('GunSynth' -as [type])) { Add-Type -TypeDefinition $code -Language CSharp }
New-Item -ItemType Directory -Force $OutDir | Out-Null

function Save-Sound($name, $x, $drive, $wet) {
    [GunSynth]::Room($x, $wet, 0.78)
    [GunSynth]::Finish($x, $drive)
    [GunSynth]::Wav((Join-Path $OutDir "$name.wav"), $x)
    "{0,-34} {1:N2}s" -f "$name.wav", ($x.Length / 44100.0)
}

# 1. Flintlock: click-fssst, then the black-powder BOOM
$x = [GunSynth]::Empty(0.9)
[GunSynth]::Mix($x, [GunSynth]::FlintStrike(1.0), 0, 0.35)
[GunSynth]::Mix($x, [GunSynth]::Shot(0.8, 0.9, 0.07, 1400, 1.3, 0.11, 150, 42), [GunSynth]::At(0.085), 1)
Save-Sound '1_flintlock' $x 1.2 0.3

# 2. Flintlock, snappy: shorter strike and a tighter boom (for fast fire / sneak bursts)
$x = [GunSynth]::Empty(0.6)
[GunSynth]::Mix($x, [GunSynth]::FlintStrike(0.6), 0, 0.3)
[GunSynth]::Mix($x, [GunSynth]::Shot(0.55, 1.1, 0.045, 1900, 1.0, 0.07, 170, 55), [GunSynth]::At(0.045), 1)
Save-Sound '2_flintlock_snappy' $x 1.3 0.2

# 3. Hand cannon: heavy, deep, big tail
$x = [GunSynth]::Empty(1.3)
[GunSynth]::Mix($x, [GunSynth]::FlintStrike(1.0), 0, 0.25)
[GunSynth]::Mix($x, [GunSynth]::Shot(1.2, 0.8, 0.09, 1000, 1.5, 0.14, 110, 34), [GunSynth]::At(0.09), 1)
Save-Sound '3_hand_cannon' $x 1.4 0.45

# 4. Shot + bone rattle: a punchy shot, and his bones rattle right after
$x = [GunSynth]::Empty(0.85)
[GunSynth]::Mix($x, [GunSynth]::Shot(0.6, 1.0, 0.055, 1600, 1.2, 0.09, 160, 48), 0, 1)
[GunSynth]::Mix($x, [GunSynth]::Rattle(11, 0.022, 0.04, 0.86, 1.04), [GunSynth]::At(0.11), 1.1)
Save-Sound '4_shot_bonerattle' $x 1.2 0.2

# 5. Flintlock + bone rattle: the full pirate version
$x = [GunSynth]::Empty(1.0)
[GunSynth]::Mix($x, [GunSynth]::FlintStrike(0.8), 0, 0.3)
[GunSynth]::Mix($x, [GunSynth]::Shot(0.7, 0.9, 0.065, 1400, 1.3, 0.1, 150, 44), [GunSynth]::At(0.07), 1)
[GunSynth]::Mix($x, [GunSynth]::Rattle(12, 0.02, 0.038, 0.87, 1.05), [GunSynth]::At(0.19), 1.0)
Save-Sound '5_flintlock_bonerattle' $x 1.2 0.25

# 6. Shot + quick chatter: a short, tight rattle (less tail, better for rapid fire)
$x = [GunSynth]::Empty(0.6)
[GunSynth]::Mix($x, [GunSynth]::Shot(0.5, 1.1, 0.045, 1900, 1.0, 0.07, 170, 55), 0, 1)
[GunSynth]::Mix($x, [GunSynth]::Rattle(7, 0.016, 0.026, 0.8, 1.0), [GunSynth]::At(0.08), 1.1)
Save-Sound '6_shot_quickchatter' $x 1.3 0.18

# Rattle on its own, to judge the bones
$x = [GunSynth]::Empty(0.6)
[GunSynth]::Mix($x, [GunSynth]::Rattle(12, 0.02, 0.038, 0.87, 1.05), 0, 1)
Save-Sound '7_bonerattle_only' $x 1.5 0.15
