package com.eehiv.shooter;

import android.app.Activity;
import android.content.Context;
import android.os.Bundle;
import android.os.SystemClock;
import android.graphics.Canvas;
import android.graphics.Paint;
import android.graphics.Color;
import android.graphics.Typeface;
import android.opengl.GLSurfaceView;
import android.opengl.GLES20;
import android.opengl.Matrix;
import android.media.AudioAttributes;
import android.media.SoundPool;
import android.speech.tts.TextToSpeech;
import android.view.MotionEvent;
import android.view.View;
import android.view.WindowManager;
import android.widget.FrameLayout;
import java.io.File;
import java.io.FileOutputStream;
import java.util.Locale;
import java.util.Random;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.FloatBuffer;
import javax.microedition.khronos.egl.EGLConfig;
import javax.microedition.khronos.opengles.GL10;

public class MainActivity extends Activity {
    private RaceRenderer renderer;
    private RaceAudio audio;
    private GLSurfaceView surface;
    private TextToSpeech tts;
    private volatile boolean ttsReady=false;
    private long nextVocal;
    @Override public void onCreate(Bundle b) {
        super.onCreate(b);
        getWindow().setFlags(WindowManager.LayoutParams.FLAG_FULLSCREEN,WindowManager.LayoutParams.FLAG_FULLSCREEN);
        getWindow().getDecorView().setSystemUiVisibility(5894|1024|512);
        audio=new RaceAudio(); RaceAudio.context=this; audio.init();
        tts=new TextToSpeech(this,status->{if(status==TextToSpeech.SUCCESS&&tts!=null){try{int languageResult=tts.setLanguage(new Locale("ru"));ttsReady=languageResult!=TextToSpeech.LANG_MISSING_DATA&&languageResult!=TextToSpeech.LANG_NOT_SUPPORTED;if(ttsReady){tts.setPitch(.72f);tts.setSpeechRate(1.12f);}}catch(Exception ignored){ttsReady=false;}}});
        FrameLayout root=new FrameLayout(this);
        surface=new GLSurfaceView(this);
        surface.setEGLContextClientVersion(2);
        renderer=new RaceRenderer(audio);
        surface.setRenderer(renderer);
        surface.setRenderMode(GLSurfaceView.RENDERMODE_CONTINUOUSLY);
        root.addView(surface,new FrameLayout.LayoutParams(-1,-1));
        root.addView(new RaceControls(),new FrameLayout.LayoutParams(-1,-1));
        setContentView(root);
    }
    @Override protected void onResume(){super.onResume();if(surface!=null)surface.onResume();}
    @Override protected void onPause(){if(surface!=null)surface.onPause();if(tts!=null){try{tts.stop();}catch(Exception ignored){}}super.onPause();}
    @Override protected void onDestroy(){if(audio!=null)audio.release();if(tts!=null){try{tts.stop();tts.shutdown();}catch(Exception ignored){}}super.onDestroy();}
    private class RaceControls extends View {
        Paint p=new Paint(3);
        RaceControls(){super(MainActivity.this);setLayerType(View.LAYER_TYPE_SOFTWARE,null);}
        void rect(Canvas c,float l,float t,float r,float b,int col,float rad){p.setColor(col);c.drawRoundRect(l,t,r,b,rad,rad,p);}
        void txt(Canvas c,String s,float x,float y,float size,int col){p.setColor(col);p.setTextSize(size);p.setTypeface(Typeface.create("sans-serif-condensed",Typeface.BOLD));p.setTextAlign(Paint.Align.CENTER);c.drawText(s,x,y,p);}
        @Override protected void onDraw(Canvas c){
            float w=getWidth(),h=getHeight();
            if(renderer==null)return;
            if(!renderer.menu&&!renderer.finished&&ttsReady&&tts!=null&&SystemClock.uptimeMillis()>nextVocal){String[] lines={"Еехив, еехив, еехив!","Шакал, шакал, шакал!","Еехив! Шакал!"};try{tts.speak(lines[(int)(Math.random()*lines.length)],TextToSpeech.QUEUE_FLUSH,null,"race-vocal");}catch(Exception ignored){}nextVocal=SystemClock.uptimeMillis()+12000+(long)(Math.random()*7000);}
            if(renderer.menu){
                p.setShader(null);c.drawColor(0xff080d16);
                p.setColor(0xff121e30);c.drawRect(0,h*.50f,w,h,p);
                txt(c,"SHACAL",w/2,h*.19f,h*.14f,0xfff5f7fb);
                txt(c,"STREET RACING",w/2,h*.25f,h*.045f,0xffffa52e);
                txt(c,"YOU ARE  *ШАКАЛ*",w/2,h*.34f,h*.040f,0xffd7e5f7);
                rect(c,w*.33f,h*.43f,w*.67f,h*.56f,0xffed7628,18);
                txt(c,"START RACE",w/2,h*.515f,h*.047f,Color.WHITE);
                rect(c,w*.19f,h*.62f,w*.81f,h*.73f,0xff20344e,14);
                txt(c,"TRACK: "+renderer.trackNames[renderer.track],w/2,h*.687f,h*.036f,Color.WHITE);
                rect(c,w*.19f,h*.77f,w*.81f,h*.87f,0xff20344e,14);
                txt(c,"CAR: "+renderer.carNames[renderer.car],w/2,h*.835f,h*.036f,Color.WHITE);
                txt(c,"TAP TRACK / CAR TO CHANGE",w/2,h*.94f,h*.025f,0xff91a8c4);
                postInvalidateDelayed(100);return;
            }
            // compact race HUD
            rect(c,w*.36f,h*.025f,w*.64f,h*.105f,0xb9000000,14);
            txt(c,"LAP "+renderer.lap+" / 3     "+renderer.positionText(),w*.50f,h*.073f,h*.034f,Color.WHITE);
            rect(c,w*.035f,h*.035f,w*.19f,h*.145f,0xb9000000,12);
            txt(c,String.format(Locale.US,"%03d",Math.max(0,(int)renderer.speed))+" KM/H",w*.112f,h*.095f,h*.046f,0xffffd18a);
            txt(c,renderer.trackNames[renderer.track],w*.12f,h*.17f,h*.026f,Color.WHITE);
            // steering paddles
            rect(c,w*.035f,h*.76f,w*.19f,h*.95f,steer<0?0xffef782b:0x99506178,24);
            txt(c,"◀",w*.112f,h*.875f,h*.095f,Color.WHITE);
            rect(c,w*.215f,h*.76f,w*.37f,h*.95f,steer>0?0xffef782b:0x99506178,24);
            txt(c,"▶",w*.292f,h*.875f,h*.095f,Color.WHITE);
            rect(c,w*.79f,h*.68f,w*.96f,h*.95f,gas?0xffff812b:0xb94a5668,22);
            txt(c,"GAS",w*.875f,h*.835f,h*.052f,Color.WHITE);
            rect(c,w*.66f,h*.78f,w*.77f,h*.95f,brake?0xffd94b43:0xb94a5668,18);
            txt(c,"BRAKE",w*.715f,h*.88f,h*.027f,Color.WHITE);
            rect(c,w*.43f,h*.86f,w*.57f,h*.95f,0x99506178,14);
            txt(c,"DRIFT",w*.50f,h*.915f,h*.026f,Color.WHITE);
            // rival names and progress
            txt(c,"RIVALS  "+renderer.rivalsLine(),w*.5f,h*.135f,h*.027f,0xffe6edf7);
            if(renderer.finished){
                rect(c,w*.22f,h*.34f,w*.78f,h*.66f,0xe90a1220,24);
                txt(c,renderer.won?"RACE WON!":"FINISH",w/2,h*.45f,h*.075f,0xffffa52e);
                txt(c,"TAP TO RETURN TO MENU",w/2,h*.55f,h*.032f,Color.WHITE);
            }
            postInvalidateDelayed(35);
        }
        float steer=0;boolean gas=false,brake=false;
        @Override public boolean onTouchEvent(MotionEvent e){
            float x=e.getX(),y=e.getY(),w=getWidth(),h=getHeight();
            int a=e.getActionMasked();
            if(renderer.menu){
                if(a==MotionEvent.ACTION_UP){
                    if(y>h*.40f&&y<h*.58f)renderer.startRace();
                    else if(y>h*.60f&&y<h*.75f)renderer.track=(renderer.track+1)%renderer.trackNames.length;
                    else if(y>h*.76f&&y<h*.89f)renderer.car=(renderer.car+1)%renderer.carNames.length;
                    invalidate();
                }return true;
            }
            if(renderer.finished){if(a==MotionEvent.ACTION_UP){renderer.menu=true;invalidate();}return true;}
            if(a==MotionEvent.ACTION_DOWN||a==MotionEvent.ACTION_POINTER_DOWN||a==MotionEvent.ACTION_MOVE){
                steer=0;gas=false;brake=false;
                for(int i=0;i<e.getPointerCount();i++){
                    float px=e.getX(i),py=e.getY(i);
                    if(py>h*.70f&&px<w*.40f)steer=px<w*.20f?-1:1;
                    if(py>h*.65f&&px>w*.77f)gas=true;
                    if(py>h*.75f&&px>w*.63f&&px<w*.79f)brake=true;
                    if(py>h*.82f&&px>w*.40f&&px<w*.60f)renderer.drifting=true;
                }
                renderer.steer=steer;renderer.gas=gas;renderer.brake=brake;
                invalidate();return true;
            }
            if(a==MotionEvent.ACTION_UP||a==MotionEvent.ACTION_POINTER_UP||a==MotionEvent.ACTION_CANCEL){
                steer=0;gas=false;brake=false;renderer.steer=0;renderer.gas=false;renderer.brake=false;renderer.drifting=false;invalidate();return true;
            }
            return true;
        }
    }

    static class RaceAudio {
        static Context context;
        SoundPool pool;int musicId,ready;File musicFile;
        void init(){
            try{
                AudioAttributes at=new AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME).setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build();
                pool=new SoundPool.Builder().setMaxStreams(2).setAudioAttributes(at).build();
                musicFile=new FileHolder().write(context,makePhonk());
                musicId=pool.load(musicFile.getAbsolutePath(),1);
                pool.setOnLoadCompleteListener((sp,id,status)->{if(status==0)sp.play(id,.55f,.55f,1,-1,1f);});
            }catch(Exception ignored){}
        }
        short[] makePhonk(){
            int rate=22050,n=rate*16;short[] out=new short[n];Random r=new Random();
            int[] bass={55,55,65,49,55,73,65,49};int[] cow={440,523,659,523,392,494,587,494};
            for(int i=0;i<n;i++){
                double t=i/(double)rate;int step=(int)(t*2.1667)%16;double beat=t*2.1667;
                double kickPhase=(beat%1.0)*Math.PI*2;
                double kick=(step%4==0?Math.sin(kickPhase*2.2)*Math.exp(-(beat%1)*9)*.95:0);
                double bassPhase=2*Math.PI*bass[(int)(t*2.1667)%8]*t;
                double sub=Math.sin(bassPhase)+.35*Math.sin(bassPhase*2);
                double snare=(step==4||step==12)?(r.nextDouble()*2-1)*Math.exp(-((beat%1))*13)*.38:0;
                double hat=(step%2==1)?(r.nextDouble()*2-1)*.10:0;
                double cowbell=Math.sin(2*Math.PI*cow[(int)(t*4.333)%8]*t)*((step%4==2)?.16:0);
                double v=Math.tanh(kick*.9+sub*.34+snare+hat+cowbell);
                double fade=Math.min(1,Math.min(t*5,(16-t)*5));
                out[i]=(short)(v*fade*17000);
            }return out;
        }
        void release(){if(pool!=null){pool.release();pool=null;}}
        static class FileHolder{
            File write(Context context,short[] a)throws Exception{
                File f=new File(context.getCacheDir(),"shacal_phonk.wav");java.io.FileOutputStream o=new java.io.FileOutputStream(f);
                int bytes=a.length*2;o.write(new byte[]{'R','I','F','F'});wi(o,36+bytes);o.write(new byte[]{'W','A','V','E','f','m','t',' '});wi(o,16);ws(o,1);ws(o,1);wi(o,22050);wi(o,44100);ws(o,2);ws(o,16);o.write(new byte[]{'d','a','t','a'});wi(o,bytes);
                for(short s:a){o.write(s&255);o.write((s>>8)&255);}o.close();return f;
            }
            void wi(FileOutputStream o,int v)throws Exception{o.write(v&255);o.write((v>>8)&255);o.write((v>>16)&255);o.write((v>>24)&255);}
            void ws(FileOutputStream o,int v)throws Exception{o.write(v&255);o.write((v>>8)&255);}
        }
    }

    static class Racer {String name;float z,lane,speed;int color;Racer(String n,float zz,float ll,float sp,int c){name=n;z=zz;lane=ll;speed=sp;color=c;}}
    static class RaceRenderer implements GLSurfaceView.Renderer{
        volatile boolean menu=true,finished=false,won=false,gas=false,brake=false,drifting=false;
        volatile float steer=0,speed=0;
        int track=0,car=0,lap=1;
        String[] trackNames={"NEON CITY","COAST HIGHWAY","DESERT RUN"};
        String[] carNames={"COUPE GT","NIGHT RS","V8 MUSCLE"};
        String[] names={"rightcod","eehiv","numpadov"};
        Racer[] rivals=new Racer[3];int rivalCount=3;
        float playerZ=0,playerLane=0,roadWidth=13f,steerVelocity=0;
        float[] projection=new float[16],view=new float[16],model=new float[16],vp=new float[16],mvp=new float[16];
        FloatBuffer cube;int program,pos,color,mvpLoc,tint;
        long last=0,startTime=0;Random random=new Random();RaceAudio audio;
        RaceRenderer(RaceAudio a){audio=a;}
        String positionText(){int posi=1;for(int i=0;i<rivalCount;i++)if(rivals[i].z>playerZ)posi++;return posi+" / "+(rivalCount+1);}
        String rivalsLine(){String s="";for(int i=0;i<rivalCount;i++){if(i>0)s+="   ";s+=rivals[i].name;}return s;}
        void startRace(){
            // Prepare every race object before exposing the running state to the GL thread.
            finished=false;won=false;speed=0;playerZ=0;playerLane=0;lap=1;startTime=SystemClock.uptimeMillis();
            String[] copy=names.clone();for(int i=copy.length-1;i>0;i--){int j=random.nextInt(i+1);String t=copy[i];copy[i]=copy[j];copy[j]=t;}
            rivalCount=2+random.nextInt(2);
            int[] colors={0xffdb3d34,0xff267be8,0xffe4bd36};
            for(int i=0;i<rivalCount;i++)rivals[i]=new Racer(copy[i],25+i*24,(i%2==0? -2.6f:2.6f),23+random.nextFloat()*7,colors[i]);
            menu=false;
        }
        @Override public void onSurfaceCreated(GL10 gl,EGLConfig c){
            GLES20.glClearColor(.34f,.48f,.64f,1);GLES20.glEnable(GLES20.GL_DEPTH_TEST);
            String vs="uniform mat4 uMVP;attribute vec3 aPos;void main(){gl_Position=uMVP*vec4(aPos,1.0);}";
            String fs="precision mediump float;uniform vec4 uTint;void main(){gl_FragColor=uTint;}";
            int v=shader(35633,vs),f=shader(35632,fs);program=GLES20.glCreateProgram();GLES20.glAttachShader(program,v);GLES20.glAttachShader(program,f);GLES20.glLinkProgram(program);
            pos=GLES20.glGetAttribLocation(program,"aPos");mvpLoc=GLES20.glGetUniformLocation(program,"uMVP");tint=GLES20.glGetUniformLocation(program,"uTint");
            float[] q=cubeData();
            cube=ByteBuffer.allocateDirect(q.length*4).order(ByteOrder.nativeOrder()).asFloatBuffer();cube.put(q).position(0);
        }
        float[] cubeData(){
            float[][] faces={
                {-.5f,-.5f,.5f,.5f,-.5f,.5f,.5f,.5f,.5f,-.5f,.5f,.5f},
                {.5f,-.5f,-.5f,-.5f,-.5f,-.5f,-.5f,.5f,-.5f,.5f,.5f,-.5f},
                {-.5f,-.5f,-.5f,-.5f,-.5f,.5f,-.5f,.5f,.5f,-.5f,.5f,-.5f},
                {.5f,-.5f,.5f,.5f,-.5f,-.5f,.5f,.5f,-.5f,.5f,.5f,.5f},
                {-.5f,.5f,.5f,.5f,.5f,.5f,.5f,.5f,-.5f,-.5f,.5f,-.5f},
                {-.5f,-.5f,-.5f,.5f,-.5f,-.5f,.5f,-.5f,.5f,-.5f,-.5f,.5f}
            };
            float[] out=new float[108];int at=0;int[] order={0,1,2,0,2,3};
            for(float[] face:faces)for(int index:order){out[at++]=face[index*3];out[at++]=face[index*3+1];out[at++]=face[index*3+2];}
            return out;
        }
        int shader(int type,String src){int s=GLES20.glCreateShader(type);GLES20.glShaderSource(s,src);GLES20.glCompileShader(s);return s;}
        @Override public void onSurfaceChanged(GL10 gl,int w,int h){GLES20.glViewport(0,0,w,h);Matrix.perspectiveM(projection,0,66,(float)w/h,.1f,400);}
        void box(float x,float y,float z,float sx,float sy,float sz,int rgb){
            Matrix.setIdentityM(model,0);Matrix.translateM(model,0,x,y,z);Matrix.scaleM(model,0,sx,sy,sz);Matrix.multiplyMM(mvp,0,vp,0,model,0);
            GLES20.glUniformMatrix4fv(mvpLoc,1,false,mvp,0);GLES20.glUniform4f(tint,((rgb>>16)&255)/255f,((rgb>>8)&255)/255f,(rgb&255)/255f,1);
            cube.position(0);GLES20.glEnableVertexAttribArray(pos);GLES20.glVertexAttribPointer(pos,3,GLES20.GL_FLOAT,false,12,cube);GLES20.glDrawArrays(GLES20.GL_TRIANGLES,0,36);
        }
        float curve(float z){if(track==0)return (float)Math.sin(z*.010f)*10+(float)Math.sin(z*.025f)*2.5f;if(track==1)return (float)Math.sin(z*.006f)*16+(float)Math.sin(z*.018f)*4;return (float)Math.sin(z*.008f)*12+(float)Math.sin(z*.031f)*2;}
        int asphalt(){return track==0?0xff252a35:(track==1?0xff343b40:0xff494039);}
        void carModel(float x,float z,int body){
            box(x,.72f,z,2.0f,.65f,4.0f,body);
            box(x,1.18f,z-.15f,1.55f,.62f,1.85f,0xff172332);
            box(x,1.22f,z+.75f,1.62f,.22f,1.2f,body);
            box(x-.55f,1.45f,z-.2f,.48f,.25f,.08f,0xff8fc8e8);box(x+.55f,1.45f,z-.2f,.48f,.25f,.08f,0xff8fc8e8);
            for(int side=-1;side<=1;side+=2)for(int axle=-1;axle<=1;axle+=2){
                box(x+side*1.02f,.43f,z+axle*1.25f,.34f,.78f,.85f,0xff101318);
                box(x+side*1.20f,.43f,z+axle*1.25f,.06f,.34f,.38f,0xff7c8793);
            }
            box(x-.62f,.78f,z+2.03f,.42f,.18f,.08f,0xffffe8a4);box(x+.62f,.78f,z+2.03f,.42f,.18f,.08f,0xffffe8a4);
            box(x-.62f,.78f,z-2.03f,.42f,.18f,.08f,0xffff392b);box(x+.62f,.78f,z-2.03f,.42f,.18f,.08f,0xffff392b);
        }
        void scenery(float z){
            float cx=curve(z);
            if(track==0){
                box(cx-15,4,z,1,8,1,0xff263c54);box(cx+15,4,z,1,8,1,0xff263c54);
                box(cx-15,8,z,1.3f,.35f,1.3f,0xffed5caa);box(cx+15,8,z,1.3f,.35f,1.3f,0xff35c9ed);
            }else if(track==1){
                box(cx-18,2,z,1,4,1,0xff4c7660);box(cx+18,2,z,1,4,1,0xff4c7660);
                box(cx-20,.6f,z,3,1,2,0xff287fbd);box(cx+20,.6f,z,3,1,2,0xff287fbd);
            }else{
                box(cx-16,3,z,3,6,3,0xff806044);box(cx+16,3,z,4,6,4,0xff96714b);
            }
        }
        @Override public void onDrawFrame(GL10 gl){
            long now=SystemClock.uptimeMillis();float dt=last==0?.016f:Math.min(.05f,(now-last)/1000f);last=now;
            if(!menu&&!finished){
                float target=gas?44:(brake?9:18);speed+=(target-speed)*dt*(gas?1.25f:2.2f);
                if(drifting)speed=Math.max(0,speed-2*dt);
                steerVelocity+=(steer-steerVelocity)*dt*5;
                playerLane+=steerVelocity*dt*(drifting?7.5f:4.7f);
                playerLane*=1f-dt*.045f;
                playerLane=Math.max(-4.2f,Math.min(4.2f,playerLane));
                playerZ+=speed*dt;
                for(int i=0;i<rivalCount;i++){
                    Racer r=rivals[i];r.z+=r.speed*dt;
                    if(r.z<playerZ-10){r.z=playerZ+90+random.nextInt(80);r.lane=(random.nextFloat()-.5f)*6;}
                }
                lap=Math.min(3,(int)(playerZ/650)+1);
                if(playerZ>1950){finished=true;won=positionText().startsWith("1");}
                if(speed<0)speed=0;
            }
            GLES20.glClear(GLES20.GL_COLOR_BUFFER_BIT|GLES20.GL_DEPTH_BUFFER_BIT);
            float camX=curve(playerZ)+playerLane;
            Matrix.setLookAtM(view,0,camX,1.72f,playerZ-5.8f,camX,1.8f,playerZ+28,0,1,0);
            Matrix.multiplyMM(vp,0,projection,0,view,0);GLES20.glUseProgram(program);
            int grass=track==0?0xff142b24:(track==1?0xff24533c:0xff705536);
            for(int k=0;k<45;k++){
                float z=playerZ-8+k*7;float cx=curve(z);
                box(cx, -1.05f,z,110,1,8,grass);
                box(cx,-.48f,z,roadWidth,.18f,8,asphalt());
                box(cx-roadWidth*.52f,-.38f,z,.38f,.34f,8,0xffd8d6ca);
                box(cx+roadWidth*.52f,-.38f,z,.38f,.34f,8,0xffd8d6ca);
                if(k%2==0)box(cx,-.365f,z, .20f,.025f,2.2f,0xffe8e4d7);
                if(k%5==0)scenery(z);
            }
            // Opponents exist only after a race has been started.
            if(!menu&&rivals!=null){
                for(int i=0;i<rivalCount&&i<rivals.length;i++){
                    Racer r=rivals[i];
                    if(r!=null){float z=r.z;carModel(curve(z)+r.lane,z,r.color);}
                }
            }
            // First-person hood, dashboard, instrument binnacle and steering wheel
            box(camX,1.02f,playerZ+1.25f,2.05f,.28f,2.25f,car==0?0xff273b50:(car==1?0xff171b24:0xff6a2925));
            box(camX,1.36f,playerZ-1.25f,2.7f,.42f,.85f,0xff111923);
            box(camX,1.60f,playerZ-1.0f,1.18f,.34f,.08f,0xff344b60);
            box(camX,1.26f,playerZ-.78f,.95f,.08f,.22f,0xff090d13);
            box(camX-.60f,1.23f,playerZ-.82f,.12f,.62f,.12f,0xffc7d5df);
            box(camX+.60f,1.23f,playerZ-.82f,.12f,.62f,.12f,0xffc7d5df);
        }
    }
}