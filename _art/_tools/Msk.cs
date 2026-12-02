public static class Msk { public static bool[,] M(int[,] g,int x0,int y0,int x1,int y1){ int C=g.GetLength(0),R=g.GetLength(1); var op=new bool[C,R];
 for(int y=0;y<R;y++)for(int x=0;x<C;x++){int c=g[x,y]; int s=((c>>16)&255)+((c>>8)&255)+(c&255); op[x,y]= s>60 || (x>=x0&&x<=x1&&y>=y0&&y<=y1);} return op; } }
