using System; using System.Collections.Generic; using System.Linq;
public static class Half {
  static int L(int c){ return ((c>>16)&255)*299/1000 + ((c>>8)&255)*587/1000 + (c&255)*114/1000; }
  // 2x2 reduce with phase (px,py); bg cells (op false) count as "bg"; majority wins, ties -> the cell with most contrast vs block mean (keeps highlights)
  public static int[,] Reduce(int[,] g, bool[,] op, int px, int py, out bool[,] oop){
    int C=g.GetLength(0), R=g.GetLength(1); int oc=(C-px+1)/2, orr=(R-py+1)/2;
    var o=new int[oc,orr]; oop=new bool[oc,orr];
    for(int y=0;y<orr;y++)for(int x=0;x<oc;x++){
      var cells=new List<int>(); int bg=0;
      for(int dy=0;dy<2;dy++)for(int dx=0;dx<2;dx++){ int sx=x*2+dx-px, sy=y*2+dy-py;
        if(sx<0||sy<0||sx>=C||sy>=R||!op[sx,sy]){bg++;continue;} cells.Add(g[sx,sy]); }
      if(bg>=3 || cells.Count==0){ oop[x,y]=false; continue; }
      oop[x,y]=true;
      var grp=cells.GroupBy(c=>c).OrderByDescending(k=>k.Count()).ToList();
      if(grp[0].Count()>=2 && (grp.Count==1 || grp[0].Count()>grp[1].Count())){ o[x,y]=grp[0].Key; continue; }
      double mean=cells.Average(c=>L(c));
      o[x,y]=cells.OrderByDescending(c=>Math.Abs(L(c)-mean)).First();
    }
    return o; }
}
