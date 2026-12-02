using System; using System.Collections.Generic; using System.Linq;
public static class Dp {
  // choose boundaries from a to b with spacing in [lo,hi] maximizing sum of smoothed edge energy
  public static int[] Bounds(double[] p, int a, int b, int lo, int hi) {
    int n = p.Length; var s = new double[n];
    for (int i=1;i<n-1;i++) s[i] = Math.Max(p[i], Math.Max(p[i-1],p[i+1]));
    var best = new double[n]; var prev = new int[n];
    for (int i=0;i<n;i++){best[i]=double.NegativeInfinity;prev[i]=-1;}
    best[a]=0;
    for (int i=a+1;i<=b;i++) for (int d=lo; d<=hi; d++){ int j=i-d; if(j<a) break; if(double.IsNegativeInfinity(best[j])) continue;
      double v=best[j]+s[i]; if(v>best[i]){best[i]=v;prev[i]=j;} }
    var r = new List<int>(); for(int i=b;i>=0;i=prev[i]){ r.Add(i); if(i==a) break; }
    r.Reverse(); return r.ToArray();
  }
  public static int[,] Sample(byte[] buf,int W,int[] xs,int[] ys,double m){
    int cols=xs.Length-1, rows=ys.Length-1; var res=new int[cols,rows];
    for(int cy=0;cy<rows;cy++) for(int cx=0;cx<cols;cx++){
      int w=xs[cx+1]-xs[cx], h=ys[cy+1]-ys[cy];
      int x0=xs[cx]+(int)(w*m), x1=xs[cx+1]-(int)(w*m), y0=ys[cy]+(int)(h*m), y1=ys[cy+1]-(int)(h*m);
      var r=new List<int>();var g=new List<int>();var bl=new List<int>();
      for(int y=y0;y<y1;y++)for(int x=x0;x<x1;x++){int i=(y*W+x)*4; bl.Add(buf[i]);g.Add(buf[i+1]);r.Add(buf[i+2]);}
      r.Sort();g.Sort();bl.Sort(); int k=r.Count/2; res[cx,cy]=(r[k]<<16)|(g[k]<<8)|bl[k]; }
    return res; }
}
