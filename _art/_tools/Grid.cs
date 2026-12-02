public static class Grid { public static int[,] Px(byte[] b,int W,int H,out bool[,] op){ var g=new int[W,H]; op=new bool[W,H];
 for(int y=0;y<H;y++)for(int x=0;x<W;x++){int i=(y*W+x)*4; g[x,y]=(b[i+2]<<16)|(b[i+1]<<8)|b[i]; op[x,y]=b[i+3]>128;} return g; }
 public static void Set(int[,] g,bool[,] op,int x,int y,int c,bool o){ g[x,y]=c; op[x,y]=o; } }
