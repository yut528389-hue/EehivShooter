package com.eehiv.shooter;

import android.app.Activity;
import android.os.Bundle;
import android.os.SystemClock;
import android.graphics.Canvas;
import android.graphics.Paint;
import android.graphics.Color;
import android.graphics.Typeface;
import android.opengl.GLSurfaceView;
import android.opengl.GLES20;
import android.opengl.Matrix;
import android.media.SoundPool;
import android.media.AudioAttributes;
import android.view.MotionEvent;
import android.view.View;
import android.view.WindowManager;
import android.widget.FrameLayout;
import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.FloatBuffer;
import java.util.Random;
import javax.microedition.khronos.egl.EGLConfig;
import javax.microedition.khronos.opengles.GL10;

public class MainActivity extends Activity {
    private ArenaRenderer renderer;
    private SoundEngine sound;

    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        getWindow().setFlags(WindowManager.LayoutParams.FLAG_FULLSCREEN, WindowManager.LayoutParams.FLAG_FULLSCREEN);
        getWindow().getDecorView().setSystemUiVisibility(5894 | 1024 | 512);
        sound = new SoundEngine();
        sound.init();
        FrameLayout root = new FrameLayout(this);
        GLSurfaceView game = new GLSurfaceView(this);
        game.setEGLContextClientVersion(2);
        renderer = new ArenaRenderer(sound);
        game.setRenderer(renderer);
        game.setRenderMode(GLSurfaceView.RENDERMODE_CONTINUOUSLY);
        root.addView(game, new FrameLayout.LayoutParams(-1, -1));
        root.addView(new Controls(), new FrameLayout.LayoutParams(-1, -1));
        setContentView(root);
    }

    @Override protected void onDestroy() {
        if (sound != null) sound.release();
        super.onDestroy();
    }

    class Controls extends View {
        Paint p = new Paint(3);
        float joyX, joyY, downX, downY;
        boolean moving, shooting, jumping, crouching;
        Controls() { super(MainActivity.this); setLayerType(View.LAYER_TYPE_SOFTWARE, null); }
        void circle(Canvas c,float x,float y,float r,int color){p.setColor(color);c.drawCircle(x,y,r,p);}
        void label(Canvas c,String s,float x,float y,float size){p.setColor(Color.WHITE);p.setTextSize(size);p.setTypeface(Typeface.create("sans-serif-condensed",Typeface.BOLD));p.setTextAlign(Paint.Align.CENTER);c.drawText(s,x,y,p);}
        @Override protected void onDraw(Canvas c) {
            super.onDraw(c);
            float w=getWidth(),h=getHeight();
            p.setColor(0x99ffffff);p.setStrokeWidth(3);
            c.drawLine(w/2-13,h/2,w/2-4,h/2,p);c.drawLine(w/2+4,h/2,w/2+13,h/2,p);
            c.drawLine(w/2,h/2-13,w/2,h/2-4,p);c.drawLine(w/2,h/2+4,w/2,h/2+13,p);
            p.setColor(0x99000000);c.drawRoundRect(w*.06f,h*.055f,w*.94f,h*.085f,12,12,p);
            p.setColor(0xff35d07f);c.drawRoundRect(w*.06f,h*.055f,w*(.06f+.88f*renderer.playerHp/100f),h*.085f,12,12,p);
            label(c,"PLAYER  "+(int)renderer.playerHp,w*.22f,h*.045f,w*.038f);
            p.setColor(0x99000000);c.drawRoundRect(w*.06f,h*.105f,w*.94f,h*.135f,12,12,p);
            p.setColor(0xffef5555);c.drawRoundRect(w*.06f,h*.105f,w*(.06f+.88f*renderer.botHp/100f),h*.135f,12,12,p);
            label(c,"EEHIV  "+(int)renderer.botHp,w*.5f,h*.097f,w*.038f);
            if(renderer.inMenu){
                p.setColor(0xdd101827);c.drawRect(0,0,w,h,p);
                label(c,"EEHIV SHOOTER",w/2,h*.22f,h*.10f);
                label(c,"3D FIRST PERSON DUEL",w/2,h*.30f,h*.035f);
                p.setColor(0xff263b55);c.drawRoundRect(w*.35f,h*.39f,w*.65f,h*.53f,18,18,p);label(c,"PLAY",w/2,h*.475f,h*.055f);
                p.setColor(0xff354b65);c.drawRoundRect(w*.25f,h*.59f,w*.75f,h*.70f,16,16,p);label(c,"MAP: "+renderer.mapNames[renderer.mapIndex]+"  < >",w/2,h*.655f,h*.032f);
                p.setColor(0xff354b65);c.drawRoundRect(w*.25f,h*.74f,w*.75f,h*.85f,16,16,p);label(c,"WEAPON: "+renderer.weaponNames[renderer.weaponIndex]+"  < >",w/2,h*.805f,h*.032f);
                postInvalidateDelayed(80);return;
            }
            float jx=w*.19f,jy=h*.81f;
            circle(c,jx,jy,w*.105f,0x55222222);
            p.setStyle(Paint.Style.STROKE);p.setStrokeWidth(4);p.setColor(0x99ffffff);c.drawCircle(jx,jy,w*.105f,p);p.setStyle(Paint.Style.FILL);
            circle(c,moving?jx+joyX*w*.065f:jx,moving?jy+joyY*h*.065f:jy,w*.045f,0x99dce8f5);
            float sx=w*.84f, sy=h*.80f;
            circle(c,sx,sy,w*.095f,shooting?0xccff684e:0x995b2630);
            p.setStyle(Paint.Style.STROKE);p.setStrokeWidth(4);p.setColor(0xddffffff);c.drawCircle(sx,sy,w*.095f,p);p.setStyle(Paint.Style.FILL);
            label(c,renderer.weaponNames[renderer.weaponIndex],sx,sy+8,w*.026f);
            circle(c,w*.88f,h*.47f,w*.055f,jumping?0xcc4c9fff:0x995b7695);
            label(c,"JUMP",w*.88f,h*.47f,w*.025f);
            circle(c,w*.74f,h*.65f,w*.05f,crouching?0xcc4c9fff:0x995b7695);
            label(c,"CROUCH",w*.74f,h*.655f,w*.020f);
            if(renderer.ended){
                p.setColor(0xcc07101f);c.drawRoundRect(w*.08f,h*.38f,w*.92f,h*.60f,24,24,p);
                label(c,renderer.won?"YOU WIN!":"YOU LOST",w/2,h*.47f,w*.075f);
                label(c,"Tap here to play again",w/2,h*.535f,w*.032f);
            }
            postInvalidateDelayed(40);
        }
        @Override public boolean onTouchEvent(MotionEvent e) {
            float x=e.getX(),y=e.getY(),w=getWidth(),h=getHeight();
            int action=e.getActionMasked();
            if(action==MotionEvent.ACTION_DOWN || action==MotionEvent.ACTION_POINTER_DOWN){
                if(renderer.inMenu){if(y>h*.36f&&y<h*.55f){renderer.reset();}else if(y>h*.57f&&y<h*.72f){renderer.mapIndex=(renderer.mapIndex+1)%3;}else if(y>h*.73f&&y<h*.88f){renderer.weaponIndex=(renderer.weaponIndex+1)%3;}invalidate();return true;}
                if(renderer.ended){ if(x>w*.08f&&x<w*.92f&&y>h*.35f&&y<h*.65f) renderer.inMenu=true; invalidate(); return true; }
                if(x<w*.43f && y>h*.58f){moving=true;downX=x;downY=y;updateJoy(x,y);}
                else if(x>w*.70f && y>h*.68f){shooting=true;}
                else if(x>w*.72f && y>h*.51f){jumping=true;}
                else if(x>w*.55f && x<w*.76f && y>h*.59f){crouching=true;}
                sync();invalidate();return true;
            }
            if(action==MotionEvent.ACTION_MOVE){
                if(moving){int idx=e.findPointerIndex(e.getPointerId(0));if(idx>=0)updateJoy(e.getX(idx),e.getY(idx));}
                int pidx=e.findPointerIndex(e.getPointerId(e.getPointerCount()-1));if(pidx>=0 && e.getX(pidx)>getWidth()*.38f && e.getY(pidx)<getHeight()*.92f){float dx=e.getX(pidx)-downX;renderer.yaw+=dx/getWidth()*2.2f;downX=e.getX(pidx);}
                sync();invalidate();return true;
            }
            if(action==MotionEvent.ACTION_UP || action==MotionEvent.ACTION_POINTER_UP || action==MotionEvent.ACTION_CANCEL){
                moving=false;shooting=false;jumping=false;crouching=false;joyX=joyY=0;sync();invalidate();return true;
            }
            return true;
        }
        void updateJoy(float x,float y){joyX=Math.max(-1,Math.min(1,(x-downX)/(getWidth()*.085f)));joyY=Math.max(-1,Math.min(1,(y-downY)/(getHeight()*.085f)));}
        void sync(){renderer.moveX=joyX;renderer.moveZ=joyY;renderer.shooting=shooting;renderer.jumping=jumping;renderer.crouching=crouching;}
    }

    class SoundEngine {
        SoundPool pool;
        int shotId, hitId, jumpId, musicId;
        boolean ready;
        void init() {
            AudioAttributes a=new AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME).setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build();
            pool=new SoundPool.Builder().setMaxStreams(6).setAudioAttributes(a).build();
            try {
                shotId=pool.load(writeWav("shot.wav",makeShot()).getAbsolutePath(),1);
                hitId=pool.load(writeWav("hit.wav",makeTone(620,.12f)).getAbsolutePath(),1);
                jumpId=pool.load(writeWav("jump.wav",makeTone(360,.18f)).getAbsolutePath(),1);
                Random r=new Random();
                musicId=pool.load(writeWav("music.wav",makeMusic(r.nextInt(3))).getAbsolutePath(),1);
                pool.setOnLoadCompleteListener((sp,id,status)->{if(id==musicId&&status==0){ready=true;sp.play(musicId,.18f,.18f,1,-1,1f);}});
            } catch(Exception ignored) {}
        }
        File writeWav(String name,short[] samples)throws IOException{
            File f=new File(MainActivity.this.getCacheDir(),name);FileOutputStream o=new FileOutputStream(f);
            int bytes=samples.length*2;
            o.write(new byte[]{'R','I','F','F'});writeInt(o,36+bytes);o.write(new byte[]{'W','A','V','E','f','m','t',' '});writeInt(o,16);writeShort(o,1);writeShort(o,1);writeInt(o,22050);writeInt(o,44100);writeShort(o,2);writeShort(o,16);o.write(new byte[]{'d','a','t','a'});writeInt(o,bytes);
            for(short s:samples){o.write(s&255);o.write((s>>8)&255);}o.close();return f;
        }
        void writeInt(FileOutputStream o,int v)throws IOException{o.write(v&255);o.write((v>>8)&255);o.write((v>>16)&255);o.write((v>>24)&255);}
        void writeShort(FileOutputStream o,int v)throws IOException{o.write(v&255);o.write((v>>8)&255);}
        short[] makeShot(){int n=5000;short[] a=new short[n];Random r=new Random();for(int i=0;i<n;i++){float t=i/(float)n;float env=(1-t)*(1-t);float noise=(r.nextFloat()*2-1);float low=(float)Math.sin(i*.055);a[i]=(short)(Math.max(-1,Math.min(1,(noise*.72f+low*.28f)*env))*26000);}return a;}
        short[] makeTone(int hz,float seconds){int n=(int)(22050*seconds);short[] a=new short[n];for(int i=0;i<n;i++){float t=i/22050f;float env=(1-i/(float)n);a[i]=(short)(Math.sin(2*Math.PI*hz*t)*env*12000);}return a;}
        short[] makeMusic(int variant){
            int n=22050*10;short[] a=new short[n];int[][] notes={{262,330,392,330,294,349,440,349},{220,277,330,277,247,294,370,294},{196,247,294,247,220,262,330,262}};int[] seq=notes[variant];
            for(int i=0;i<n;i++){float t=i/22050f;int beat=(int)(t*2)%seq.length;float phase=(float)(2*Math.PI*seq[beat]*t);float wave=(float)(Math.sin(phase)*.65+Math.sin(phase*.5)*.2+Math.sin(phase*2)*.15);float fade=Math.min(1,Math.min(t*4,(10-t)*2));a[i]=(short)(wave*fade*4200);}return a;
        }
        void shot(){if(pool!=null&&shotId!=0)pool.play(shotId,.8f,.8f,2,0,1f);}
        void hit(){if(pool!=null&&hitId!=0)pool.play(hitId,.7f,.7f,2,0,1f);}
        void jump(){if(pool!=null&&jumpId!=0)pool.play(jumpId,.6f,.6f,2,0,1f);}
        void release(){if(pool!=null){pool.release();pool=null;}}
    }

    static class ArenaRenderer implements GLSurfaceView.Renderer {
        volatile float playerHp=100,botHp=100,moveX=0,moveZ=0;
        volatile boolean shooting=false,jumping=false,crouching=false,ended=false,won=false,inMenu=true;
        volatile int mapIndex=0,weaponIndex=0;
        volatile float yaw=0;
        float playerX=0,playerZ=3.0f,botX=0,botZ=-3.0f,jumpY=0,jumpV=0;
        long last=0,lastShot=0,lastBotShot=0;
        String[] mapNames={"TRAINING YARD","DESERT BASE","NIGHT CITY"};
        String[] weaponNames={"PISTOL","RIFLE","SHOTGUN"};
        float[] shotDelay={430,150,850}; float[] damage={18,8,42};
        Random random=new Random();
        SoundEngine sound;
        int program,posHandle,colorHandle,mvpHandle,tintHandle;
        FloatBuffer cube,sphere;
        float[] projection=new float[16],view=new float[16],model=new float[16],vp=new float[16],mvp=new float[16];
        static final String VERT="uniform mat4 uMVP; uniform vec4 uTint; attribute vec3 aPos; attribute vec4 aColor; varying vec4 vColor; void main(){gl_Position=uMVP*vec4(aPos,1.0);vColor=aColor*uTint;}";
        static final String FRAG="precision mediump float; varying vec4 vColor; void main(){gl_FragColor=vColor;}";
        ArenaRenderer(SoundEngine s){sound=s;}
        @Override public void onSurfaceCreated(GL10 gl,EGLConfig config){
            GLES20.glClearColor(.48f,.72f,.91f,1);GLES20.glEnable(GLES20.GL_DEPTH_TEST);
            int vs=shader(GLES20.GL_VERTEX_SHADER,VERT),fs=shader(GLES20.GL_FRAGMENT_SHADER,FRAG);
            program=GLES20.glCreateProgram();GLES20.glAttachShader(program,vs);GLES20.glAttachShader(program,fs);GLES20.glLinkProgram(program);
            posHandle=GLES20.glGetAttribLocation(program,"aPos");colorHandle=GLES20.glGetAttribLocation(program,"aColor");mvpHandle=GLES20.glGetUniformLocation(program,"uMVP");tintHandle=GLES20.glGetUniformLocation(program,"uTint");
            cube=makeCube();sphere=makeSphere();
        }
        FloatBuffer makeCube(){
            FloatBuffer b=ByteBuffer.allocateDirect(36*7*4).order(ByteOrder.nativeOrder()).asFloatBuffer();
            float[][] v={{-.5f,-.5f,.5f,.5f,-.5f,.5f,.5f,.5f,.5f,-.5f,.5f,.5f},{.5f,-.5f,-.5f,-.5f,-.5f,-.5f,-.5f,.5f,-.5f,.5f,.5f,-.5f},{-.5f,.5f,.5f,.5f,.5f,.5f,.5f,.5f,-.5f,-.5f,.5f,-.5f},{-.5f,-.5f,-.5f,.5f,-.5f,-.5f,.5f,-.5f,.5f,-.5f,-.5f,.5f},{-.5f,-.5f,-.5f,-.5f,-.5f,.5f,-.5f,.5f,.5f,-.5f,.5f,-.5f},{.5f,-.5f,.5f,.5f,-.5f,-.5f,.5f,.5f,-.5f,.5f,.5f,.5f}};
            float[][] fc={{.78f,.82f,.72f},{.48f,.58f,.42f},{.55f,.68f,.48f},{.38f,.48f,.35f},{.68f,.72f,.58f},{.42f,.52f,.38f}};
            for(int f=0;f<6;f++){int[] tri={0,1,2,0,2,3};for(int t:tri){b.put(v[f][t*3]).put(v[f][t*3+1]).put(v[f][t*3+2]);b.put(fc[f][0]).put(fc[f][1]).put(fc[f][2]).put(1);}}b.position(0);return b;
        }
        FloatBuffer makeSphere(){
            int rings=12,sectors=16;FloatBuffer b=ByteBuffer.allocateDirect(rings*sectors*6*7*4).order(ByteOrder.nativeOrder()).asFloatBuffer();
            for(int y=0;y<rings;y++)for(int x=0;x<sectors;x++){
                float a0=(float)(Math.PI*y/rings),a1=(float)(Math.PI*(y+1)/rings),b0=(float)(2*Math.PI*x/sectors),b1=(float)(2*Math.PI*(x+1)/sectors);
                float[][] q={{(float)(Math.sin(a0)*Math.cos(b0)),(float)Math.cos(a0),(float)(Math.sin(a0)*Math.sin(b0))},{(float)(Math.sin(a1)*Math.cos(b0)),(float)Math.cos(a1),(float)(Math.sin(a1)*Math.sin(b0))},{(float)(Math.sin(a1)*Math.cos(b1)),(float)Math.cos(a1),(float)(Math.sin(a1)*Math.sin(b1))},{(float)(Math.sin(a0)*Math.cos(b1)),(float)Math.cos(a0),(float)(Math.sin(a0)*Math.sin(b1))}};
                int[] tri={0,1,2,0,2,3};for(int k:tri){b.put(q[k][0]).put(q[k][1]).put(q[k][2]);b.put(.9f).put(.9f).put(.9f).put(1);}
            }b.position(0);return b;
        }
        int shader(int type,String src){int s=GLES20.glCreateShader(type);GLES20.glShaderSource(s,src);GLES20.glCompileShader(s);return s;}
        @Override public void onSurfaceChanged(GL10 gl,int width,int height){GLES20.glViewport(0,0,width,height);Matrix.perspectiveM(projection,0,62,(float)width/height,.1f,100);}
        void draw(FloatBuffer buf,int count,float x,float y,float z,float sx,float sy,float sz,float r,float g,float b){
            Matrix.setIdentityM(model,0);Matrix.translateM(model,0,x,y,z);Matrix.scaleM(model,0,sx,sy,sz);Matrix.multiplyMM(mvp,0,vp,0,model,0);
            GLES20.glUniformMatrix4fv(mvpHandle,1,false,mvp,0);GLES20.glUniform4f(tintHandle,r,g,b,1);
            buf.position(0);GLES20.glEnableVertexAttribArray(posHandle);GLES20.glEnableVertexAttribArray(colorHandle);
            GLES20.glVertexAttribPointer(posHandle,3,GLES20.GL_FLOAT,false,28,buf);buf.position(3);GLES20.glVertexAttribPointer(colorHandle,4,GLES20.GL_FLOAT,false,28,buf);buf.position(0);
            GLES20.glDrawArrays(GLES20.GL_TRIANGLES,0,count);
        }
        void box(float x,float y,float z,float sx,float sy,float sz,float r,float g,float b){draw(cube,36,x,y,z,sx,sy,sz,r,g,b);}
        void ball(float x,float y,float z,float sx,float sy,float sz,float r,float g,float b){draw(sphere,12*16*6,x,y,z,sx,sy,sz,r,g,b);}
        void character(float x,float z,float skinR,float skinG,float skinB,boolean crouch,boolean enemy){
            float legY=crouch?.22f:.38f, torsoY=crouch?.92f:1.15f, headY=crouch?1.62f:1.88f;
            float shirtR=enemy?.78f:.12f,shirtG=enemy?.12f:.38f,shirtB=enemy?.16f:.88f;
            // muscular torso, broad shoulders and chest
            ball(x,torsoY,z,.72f,.72f,.40f,shirtR,shirtG,shirtB);
            ball(x,torsoY+.22f,z-.035f,.76f,.36f,.42f,shirtR*.85f,shirtG*.85f,shirtB*.85f);
            // neck and head
            ball(x,headY-.35f,z,.22f,.25f,.22f,skinR,skinG,skinB);
            ball(x,headY,z,.34f,.39f,.32f,skinR,skinG,skinB);
            // hair, eyes
            ball(x,headY+.23f,z,.35f,.17f,.33f,.12f,.09f,.07f);
            ball(x-.12f,headY+.02f,z-.285f,.045f,.055f,.025f,.05f,.04f,.03f);
            ball(x+.12f,headY+.02f,z-.285f,.045f,.055f,.025f,.05f,.04f,.03f);
            // big rounded biceps and forearms
            for(int side=-1;side<=1;side+=2){
                float ax=x+side*.49f;
                ball(ax,torsoY+.13f,z,.30f,.34f,.30f,skinR,skinG,skinB);
                ball(x+side*.63f,torsoY-.20f,z-.015f,.22f,.38f,.23f,skinR*.95f,skinG*.95f,skinB*.95f);
                ball(x+side*.66f,legY,z-.02f,.16f,.20f,.17f,skinR,skinG,skinB);
                ball(x+side*.20f,legY-.38f,z,.19f,.42f,.20f,.16f,.18f,.22f);
                ball(x+side*.20f,.05f,z-.07f,.22f,.12f,.32f,.08f,.09f,.11f);
            }
            if(enemy){
                box(x,headY+.62f,z,.82f,.14f,.10f,.98f,.78f,.12f);
            } else {
                // simple chunky blaster in the player's right hand
                box(x+.70f,torsoY-.12f,z-.46f,.16f,.16f,.62f,.18f,.20f,.23f);
                box(x+.70f,torsoY-.12f,z-.78f,.20f,.18f,.12f,.95f,.72f,.22f);
            }
        }
        @Override public void onDrawFrame(GL10 gl){
            long now=SystemClock.uptimeMillis();float dt=last==0?.016f:Math.min(.05f,(now-last)/1000f);last=now;
            if(!ended){
                playerX+=moveX*dt*3.4f;playerZ+=moveZ*dt*2.7f;playerX=Math.max(-4,Math.min(4,playerX));playerZ=Math.max(.5f,Math.min(4.5f,playerZ));
                if(jumping&&jumpY<=0){jumpV=5.0f;if(sound!=null)sound.jump();}
                jumpY+=jumpV*dt;jumpV-=12*dt;if(jumpY<0){jumpY=0;jumpV=0;}
                if(shooting&&now-lastShot>shotDelay[weaponIndex]){lastShot=now;if(sound!=null)sound.shot();float dx=botX-playerX,dz=botZ-playerZ;float dist=(float)Math.sqrt(dx*dx+dz*dz);float dot=(dx*(float)Math.sin(yaw)+dz*(-(float)Math.cos(yaw)))/Math.max(.01f,dist);if(dist<13 && dot>.90f && Math.abs(botX-playerX)<3.0f){botHp=Math.max(0,botHp-damage[weaponIndex]-random.nextInt(5));if(sound!=null)sound.hit();if(botHp<=0){ended=true;won=true;}}}
                if(now-lastBotShot>1250){lastBotShot=now;playerHp=Math.max(0,playerHp-5-random.nextInt(8));botX+=(random.nextFloat()-.5f)*1.3f;botX=Math.max(-3.2f,Math.min(3.2f,botX));if(playerHp<=0){ended=true;won=false;}}
            }
            GLES20.glClear(GLES20.GL_COLOR_BUFFER_BIT|GLES20.GL_DEPTH_BUFFER_BIT);
            float fx=(float)Math.sin(yaw), fz=-(float)Math.cos(yaw);
            float eyeY=crouching?1.12f:1.58f;
            Matrix.setLookAtM(view,0,playerX,eyeY+jumpY,playerZ,playerX+fx,eyeY+jumpY,playerZ+fz,0,1,0);
            Matrix.multiplyMM(vp,0,projection,0,view,0);GLES20.glUseProgram(program);
            // Three original compact arenas with distinct palettes and cover layouts
            float floorR=mapIndex==0?.22f:(mapIndex==1?.58f:.12f);
            float floorG=mapIndex==0?.48f:(mapIndex==1?.43f:.17f);
            float floorB=mapIndex==0?.23f:(mapIndex==1?.22f:.24f);
            for(int x=-6;x<=6;x++)for(int z=-8;z<=6;z++){
                float shade=((x+z)&1)==0?1f:.90f;
                box(x,-.62f,z,1,1,1,floorR*shade,floorG*shade,floorB*shade);
            }
            float wallR=mapIndex==1?.68f:(mapIndex==2?.20f:.34f);
            float wallG=mapIndex==1?.48f:(mapIndex==2?.24f:.40f);
            float wallB=mapIndex==1?.25f:(mapIndex==2?.34f:.48f);
            for(int i=-6;i<=6;i++){
                box(i,.25f,-8,1,1,1,wallR,wallG,wallB);
                box(i,.25f,6,1,1,1,wallR,wallG,wallB);
            }
            for(int i=-5;i<=5;i+=2){
                box(-6,.25f,i,1,1,1,wallR*.82f,wallG*.82f,wallB*.82f);
                box(6,.25f,i,1,1,1,wallR*.82f,wallG*.82f,wallB*.82f);
            }
            // Cover blocks and raised platforms vary by arena
            if(mapIndex==0){
                box(-2,.05f,-1,1.8f,1.1f,1.2f,.30f,.38f,.44f);
                box(2,.05f,-4,1.5f,1.1f,1.2f,.34f,.43f,.50f);
                box(0,.35f,-6,2.4f,.7f,.8f,.55f,.58f,.60f);
            } else if(mapIndex==1){
                box(-2,.05f,-2,2.0f,1.3f,1.4f,.72f,.48f,.22f);
                box(2,.05f,-5,2.0f,1.3f,1.4f,.64f,.39f,.18f);
                box(0,.05f,1,2.8f,.9f,1.0f,.78f,.57f,.30f);
                box(-4,1.2f,-6,.4f,2.4f,.4f,.45f,.34f,.20f);
            } else {
                box(-2,.05f,-2,1.6f,1.8f,1.2f,.16f,.24f,.38f);
                box(2,.05f,-5,1.6f,1.8f,1.2f,.20f,.30f,.46f);
                box(0,.05f,1,2.6f,1.1f,1.0f,.13f,.20f,.34f);
                box(-4,1.4f,-6,.3f,2.8f,.3f,.12f,.62f,.78f);
                box(4,1.4f,-3,.3f,2.8f,.3f,.72f,.20f,.48f);
            }
            // Enemy character and overhead Eehiv marker
            character(botX,botZ,.83f,.65f,.50f,false,true);
            // First-person forearms, gloves and weapon silhouette
            float rx=(float)Math.cos(yaw), rz=(float)Math.sin(yaw);
            float handX=playerX+fx*.72f+rx*.34f;
            float handZ=playerZ+fz*.72f+rz*.34f;
            ball(handX-.30f,eyeY-.42f+jumpY,handZ,.20f,.19f,.28f,.72f,.48f,.34f);
            ball(handX+.02f,eyeY-.40f+jumpY,handZ-.02f,.18f,.18f,.25f,.76f,.52f,.37f);
            float gunX=handX+.13f, gunZ=handZ-.16f;
            float gunY=eyeY-.28f+jumpY;
            box(gunX,gunY,gunZ,.22f,.20f,.62f,.16f,.18f,.22f);
            box(gunX,gunY-.13f,gunZ+.10f,.16f,.28f,.20f,.10f,.12f,.15f);
            box(gunX,gunY+.10f,gunZ-.18f,.13f,.10f,.28f,.30f,.33f,.36f);
            box(gunX,gunY+.02f,gunZ-.39f,.08f,.08f,.18f,.08f,.09f,.10f);
            if(weaponIndex==1)box(gunX,gunY+.13f,gunZ-.05f,.12f,.08f,.30f,.25f,.28f,.30f);
            if(weaponIndex==2)box(gunX,gunY-.02f,gunZ-.42f,.17f,.17f,.22f,.28f,.30f,.32f);
            if(shooting&&now-lastShot<100)ball(gunX,gunY,gunZ-.58f,.14f,.14f,.14f,1f,.72f,.18f);
        }
        void reset(){playerHp=botHp=100;playerX=botX=0;playerZ=3;botZ=-3;jumpY=jumpV=0;ended=false;won=false;inMenu=false;yaw=0;lastBotShot=SystemClock.uptimeMillis();}
    }
}
