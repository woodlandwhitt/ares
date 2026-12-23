// Rain that never fell: droplets carve and fill a height map. gcc -O3 -march=native -ffast-math -shared -fPIC -o terrain.so terrain.c -lm
#include <math.h>
#include <stdlib.h>
void erode(float*h,int n,int drops,unsigned seed,float cap,float ero,float dep){
	unsigned s=seed;
	#define R() ((s=s*1664525u+1013904223u)>>8)/16777216.0f
	for(int d=0;d<drops;d++){float x=R()*(n-3)+1,y=R()*(n-3)+1,dx=0,dy=0,v=1,w=1,sed=0;
		for(int t=0;t<48;t++){int i=x,j=y;float a=x-i,b=y-j;float*p=h+j*n+i;float h00=p[0],h10=p[1],h01=p[n],h11=p[n+1];
			float gx=(h10-h00)*(1-b)+(h11-h01)*b,gy=(h01-h00)*(1-a)+(h11-h10)*a,H=h00*(1-a)*(1-b)+h10*a*(1-b)+h01*(1-a)*b+h11*a*b;
			dx=dx*.25f-gx*.75f;dy=dy*.25f-gy*.75f;float l=sqrtf(dx*dx+dy*dy);if(l<1e-6f)break;dx/=l;dy/=l;x+=dx;y+=dy;if(x<1||y<1||x>=n-2||y>=n-2)break;
			int i2=x,j2=y;float a2=x-i2,b2=y-j2;float*q=h+j2*n+i2;float N=q[0]*(1-a2)*(1-b2)+q[1]*a2*(1-b2)+q[n]*(1-a2)*b2+q[n+1]*a2*b2,dh=N-H;
			float c=fmaxf(-dh,.004f)*v*w*cap;float m;if(sed>c||dh>0){m=dh>0?fminf(dh,sed):(sed-c)*dep;sed-=m;}else{m=-fminf((c-sed)*ero,-dh);sed-=m;}
			p[0]+=m*(1-a)*(1-b);p[1]+=m*a*(1-b);p[n]+=m*(1-a)*b;p[n+1]+=m*a*b;v=sqrtf(fmaxf(0,v*v-dh*3.7f*.5f));w*=.985f;}}}
// how much sky each point sees, from eight directions
void sky(const float*h,int n,float cell,float*o){for(int j=0;j<n;j++)for(int i=0;i<n;i++){float s=0;static const int D[8][2]={{1,0},{-1,0},{0,1},{0,-1},{1,1},{-1,-1},{1,-1},{-1,1}};
	for(int k=0;k<8;k++){float m=0;for(int r=1;r<34;r+=1+r/3){int x=i+D[k][0]*r,y=j+D[k][1]*r;if(x<0||y<0||x>=n||y>=n)break;float t=(h[y*n+x]-h[j*n+i])/(r*cell*(k>3?1.414f:1));if(t>m)m=t;}s+=1-m/sqrtf(1+m*m);}o[j*n+i]=s/8;}}
