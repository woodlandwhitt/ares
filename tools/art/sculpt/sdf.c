// Smooth shapes described as a list of primitives, meshed and painted. gcc -O3 -march=native -ffast-math -fopenmp -shared -fPIC -o sdf.so sdf.c -lm
#include <math.h>
#include <string.h>
typedef struct { int type, op, mat, pat; float k, soft; float m[12]; float p[4]; float rgb[3]; float rgb2[3]; float ps; } Prim;
typedef struct { float d; float c[3]; float mat[8]; } Out;
static inline float cl(float x,float a,float b){return x<a?a:(x>b?b:x);}
static inline float len3(float x,float y,float z){return sqrtf(x*x+y*y+z*z);}
static inline unsigned hs(int x,int y,int z){unsigned h=x*374761393u+y*668265263u+z*2147483647u;h=(h^(h>>13))*1274126177u;return h^(h>>16);}
static inline float h1(int x,int y,int z){return (hs(x,y,z)&0xffffff)/16777215.0f;}
static float noise(float x,float y,float z){int i=floorf(x),j=floorf(y),k=floorf(z);float a=x-i,b=y-j,c=z-k;a=a*a*(3-2*a);b=b*b*(3-2*b);c=c*c*(3-2*c);
#define H(o,p,q) h1(i+o,j+p,k+q)
	float e=H(0,0,0)*(1-a)+H(1,0,0)*a,f=H(0,1,0)*(1-a)+H(1,1,0)*a,g=H(0,0,1)*(1-a)+H(1,0,1)*a,h=H(0,1,1)*(1-a)+H(1,1,1)*a;
	return (e*(1-b)+f*b)*(1-c)+(g*(1-b)+h*b)*c;}
static float fbm(float x,float y,float z){return noise(x,y,z)*.5f+noise(x*2.1f,y*2.1f,z*2.1f)*.27f+noise(x*4.3f,y*4.3f,z*4.3f)*.15f+noise(x*8.7f,y*8.7f,z*8.7f)*.08f;}
static float voro(float x,float y,float z){int i=floorf(x),j=floorf(y),k=floorf(z);float a=9,b=9;for(int o=-1;o<2;o++)for(int p=-1;p<2;p++)for(int q=-1;q<2;q++){
	float cx=i+o+h1(i+o,j+p,k+q),cy=j+p+h1(i+o+57,j+p,k+q),cz=k+q+h1(i+o,j+p+91,k+q);float d=len3(cx-x,cy-y,cz-z);if(d<a){b=a;a=d;}else if(d<b)b=d;}return b-a;}
static float shape(const Prim*q,float x,float y,float z,float*l){
	const float*m=q->m;float a=m[0]*x+m[1]*y+m[2]*z+m[3],b=m[4]*x+m[5]*y+m[6]*z+m[7],c=m[8]*x+m[9]*y+m[10]*z+m[11];l[0]=a;l[1]=b;l[2]=c;const float*p=q->p;
	switch(q->type){
	case 0:{float k0=len3(a/p[0],b/p[1],c/p[2]),k1=len3(a/(p[0]*p[0]),b/(p[1]*p[1]),c/(p[2]*p[2]));return k1<1e-6f?-fminf(p[0],fminf(p[1],p[2])):k0*(k0-1)/k1;} // ellipsoid
	case 1:{float h=p[2],t=cl(b/h,0,1);float r=p[0]+(p[1]-p[0])*t;float s=(p[0]-p[1])/h;return (len3(a,b-t*h,c)-r)*sqrtf(fmaxf(.2f,1-s*s));} // tapered capsule along +y, base at 0
	case 2:{float r=p[3];float dx=fabsf(a)-p[0]+r,dy=fabsf(b)-p[1]+r,dz=fabsf(c)-p[2]+r;return len3(fmaxf(dx,0),fmaxf(dy,0),fmaxf(dz,0))+fminf(fmaxf(dx,fmaxf(dy,dz)),0)-r;} // rounded box
	case 3:{float r=sqrtf(a*a+c*c)-p[0];float e=p[2]>0?b/p[2]:b;return (sqrtf(r*r+e*e)-p[1])*(p[2]>0&&p[2]<1?p[2]:1);} // torus round y
	case 4:{float r=p[2];float dx=sqrtf(a*a+c*c)-p[0]+r,dy=fabsf(b)-p[1]+r;return fminf(fmaxf(dx,dy),0)+sqrtf(fmaxf(dx,0)*fmaxf(dx,0)+fmaxf(dy,0)*fmaxf(dy,0))-r;} // cylinder along y
	}
	return 1e3f;}
static void eval(const Prim*P,int n,float x,float y,float z,Out*o){
	o->d=1e3f;o->c[0]=o->c[1]=o->c[2]=.5f;memset(o->mat,0,sizeof o->mat);
	for(int i=0;i<n;i++){const Prim*q=P+i;float l[3];float d=shape(q,x,y,z,l);float c[3]={q->rgb[0],q->rgb[1],q->rgb[2]};
		if(q->op!=1&&(q->op==2?d<q->soft:d<o->d+q->k+.02f)){ // colour only where it matters
			float t=0;
			if(q->pat==1){float w=fbm(x*9,y*9,z*9)-.5f;t=sinf((l[1]*q->p[3]+l[2]*q->ps*.55f)*q->ps+w*4.2f+fabsf(l[0])*q->ps*.35f);t=cl(t*5+.2f,0,1);}
			else if(q->pat==2){float v=voro(x*q->ps+.3f,y*q->ps,z*q->ps);t=cl((v-.09f)*16,0,1);}
			else if(q->pat==3){t=fbm(x*q->ps,y*q->ps*.3f,z*q->ps);t=cl((t-.3f)*2,0,1);}
			else if(q->pat==4){t=cl((fbm(x*q->ps,y*q->ps,z*q->ps)-.42f)*5,0,1);}
			for(int j=0;j<3;j++)c[j]+=(q->rgb2[j]-c[j])*t;}
		if(q->op==0){float k=q->k;if(k<=0){if(d<o->d){o->d=d;memcpy(o->c,c,12);memset(o->mat,0,32);o->mat[q->mat]=1;}}
			else{float h=cl(.5f+.5f*(o->d-d)/k,0,1);o->d=o->d+(d-o->d)*h-k*h*(1-h);float g=cl((h-.5f)*(1+3*(1-q->soft))+.5f,0,1);for(int j=0;j<3;j++)o->c[j]+=(c[j]-o->c[j])*g;for(int j=0;j<8;j++)o->mat[j]*=1-g;o->mat[q->mat]+=g;}}
		else if(q->op==1){float k=fmaxf(q->k,1e-4f);float h=cl(.5f-.5f*(o->d+d)/k,0,1);float nd=o->d+(-d-o->d)*h+k*h*(1-h);if(q->rgb[0]>=0){float g=h;for(int j=0;j<3;j++)o->c[j]+=(q->rgb[j]-o->c[j])*g;}o->d=nd;}
		else if(q->op==2){float g=cl(.5f-d/fmaxf(q->soft,1e-4f),0,1);if(q->k>0)g*=q->k;for(int j=0;j<3;j++)o->c[j]+=(c[j]-o->c[j])*g;if(q->mat>=0){for(int j=0;j<8;j++)o->mat[j]*=1-g;o->mat[q->mat]+=g;}}
		else if(q->op==3){ if(d<q->soft){float g=cl(1-d/q->soft,0,1);o->d+=q->k*g*g*(3-2*g);} } // a crease or a swelling
	}}
int prim_size(void){return sizeof(Prim);}
// distances on a grid, skipping blocks far from the surface
void grid(const Prim*P,int n,const float*o,float s,int nx,int ny,int nz,float*D){
	const int B=8;
	#pragma omp parallel for schedule(dynamic) collapse(2)
	for(int bi=0;bi<nx;bi+=B)for(int bj=0;bj<ny;bj+=B)for(int bk=0;bk<nz;bk+=B){
		Out q;int e=B/2;eval(P,n,o[0]+(bi+e)*s,o[1]+(bj+e)*s,o[2]+(bk+e)*s,&q);float r=B*s*.9f*1.25f;int far=fabsf(q.d)>r*1.5f;
		for(int i=bi;i<bi+B&&i<nx;i++)for(int j=bj;j<bj+B&&j<ny;j++)for(int k=bk;k<bk+B&&k<nz;k++){
			if(far)D[(i*ny+j)*nz+k]=q.d;else{Out w;eval(P,n,o[0]+i*s,o[1]+j*s,o[2]+k*s,&w);D[(i*ny+j)*nz+k]=w.d;}}}}
// fine relief by material: 0 fabric 1 hard shell 2 rubber 3 fur 4 skin or horn 5 metal 6 glass/eye 7 dust
static float relief(const Out*o,float x,float y,float z){float h=0;const float*m=o->mat;
	if(m[0]>.01f){float f=fbm(x*13,y*8,z*13),g=fbm(x*34+5,y*20,z*34);h+=m[0]*(fabsf(f-.5f)*-.012f+fabsf(g-.5f)*-.0035f);}
	if(m[1]>.01f){float v=voro(x*6.3f,y*6.3f,z*6.3f);h+=m[1]*((noise(x*90,y*90,z*90)-.5f)*.00018f-(v<.012f?.0006f:0));}
	if(m[2]>.01f)h+=m[2]*(noise(x*260,y*260,z*260)-.5f)*.0005f;
	if(m[3]>.01f){float w=noise(x*16,y*16,z*16)*5,a=noise(x*150+w,y*34,z*150+w),b=noise(x*310,y*60+3,z*310);h+=m[3]*((a-.5f)*.0021f+(b-.5f)*.0008f);}
	if(m[4]>.01f)h+=m[4]*((fbm(x*60,y*60,z*60)-.5f)*.0022f-(voro(x*48,y*48,z*48)<.09f?.0004f:0));
	if(m[5]>.01f)h+=m[5]*(noise(x*200,y*24,z*200)-.5f)*.00012f;
	if(m[7]>.01f)h+=m[7]*(fbm(x*40,y*40,z*40)-.5f)*.006f;
	return h;}
static float dd(const Prim*P,int n,float x,float y,float z){Out o;eval(P,n,x,y,z,&o);return o.d-relief(&o,x,y,z);}
// for each surface point: pull it onto the shape, then its colour, normal, roughness, metal and shade
void bake(const Prim*P,int n,int N,float*pos,const float*nrm,float*col,float*no,float*orm,float reach,float e){
	static const float R[8]={.86f,.34f,.62f,.82f,.58f,.32f,.06f,.95f},M[8]={0,0,0,0,0,.85f,0,0};
	#pragma omp parallel for schedule(dynamic,256)
	for(int i=0;i<N;i++){float*p=pos+3*i;const float*a=nrm+3*i;Out o;
		for(int s=0;s<5;s++){eval(P,n,p[0],p[1],p[2],&o);float d=cl(o.d,-reach,reach);p[0]-=a[0]*d;p[1]-=a[1]*d;p[2]-=a[2]*d;}
		eval(P,n,p[0],p[1],p[2],&o);
		float g[3]={dd(P,n,p[0]+e,p[1],p[2])-dd(P,n,p[0]-e,p[1],p[2]),dd(P,n,p[0],p[1]+e,p[2])-dd(P,n,p[0],p[1]-e,p[2]),dd(P,n,p[0],p[1],p[2]+e)-dd(P,n,p[0],p[1],p[2]-e)};
		float l=len3(g[0],g[1],g[2]);if(l<1e-9f){g[0]=a[0];g[1]=a[1];g[2]=a[2];l=1;}for(int j=0;j<3;j++)no[3*i+j]=g[j]/l;
		// shade: how much of what's just off the surface is filled
		float occ=0,tw=0;for(int s=0;s<14;s++){float u=(s+.5f)/14,th=s*2.39996f,cz=1-u*.95f,sz=sqrtf(1-cz*cz);float v[3]={cosf(th)*sz,sinf(th)*sz,cz};
			float t1[3]={a[1],-a[0],0};if(fabsf(a[2])>.9f){t1[0]=0;t1[1]=a[2];t1[2]=-a[1];}float tl=len3(t1[0],t1[1],t1[2]);for(int j=0;j<3;j++)t1[j]/=tl;
			float t2[3]={a[1]*t1[2]-a[2]*t1[1],a[2]*t1[0]-a[0]*t1[2],a[0]*t1[1]-a[1]*t1[0]};float w[3];for(int j=0;j<3;j++)w[j]=t1[j]*v[0]+t2[j]*v[1]+a[j]*v[2];
			for(int q=1;q<4;q++){float r=.012f*q*q;Out x;eval(P,n,p[0]+w[0]*r,p[1]+w[1]*r,p[2]+w[2]*r,&x);occ+=cl(1-x.d/(r*(.35f+.65f*cz)),0,1)*cz/q;tw+=cz/q;}}
		float ao=cl(1-1.15f*occ/tw,.12f,1);
		float r=0,mt=0,ms=0;for(int j=0;j<8;j++){r+=o.mat[j]*R[j];mt+=o.mat[j]*M[j];ms+=o.mat[j];}if(ms>0){r/=ms;mt/=ms;}
		float v=fbm(p[0]*11,p[1]*11,p[2]*11)-.5f;r=cl(r+v*.16f,.04f,1);
		float dirt=1+v*.16f;float rl=relief(&o,p[0],p[1],p[2]);if(o.mat[3]>.2f)dirt+=rl*70*o.mat[3];
		for(int j=0;j<3;j++)col[3*i+j]=cl(o.c[j]*dirt,0,1);orm[3*i]=ao;orm[3*i+1]=r;orm[3*i+2]=mt;}}
void values(const Prim*P,int n,int N,const float*p,float*d){
	#pragma omp parallel for
	for(int i=0;i<N;i++){Out o;eval(P,n,p[3*i],p[3*i+1],p[3*i+2],&o);d[i]=o.d;}}
