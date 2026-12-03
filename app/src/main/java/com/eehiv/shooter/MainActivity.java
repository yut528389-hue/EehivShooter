package com.eehiv.shooter;

import android.app.Activity;
import android.os.Bundle;
import android.graphics.Canvas;
import android.graphics.Paint;
import android.graphics.Color;
import android.graphics.Typeface;
import android.view.MotionEvent;
import android.view.View;
import android.view.Window;
import android.view.WindowManager;
import android.os.SystemClock;
import java.util.Random;

public class MainActivity extends Activity {
    @Override public void onCreate(Bundle b) {
        super.onCreate(b);
        getWindow().setFlags(WindowManager.LayoutParams.FLAG_FULLSCREEN, WindowManager.LayoutParams.FLAG_FULLSCREEN);
        setContentView(new Arena());
    }

    class Arena extends View {
        Paint p = new Paint(3);
        Random random = new Random();
        float playerHp=100, botHp=100;
        float playerX=.5f, botX=.5f;
        long lastBotShot=0, lastFrame=0;
        boolean ended=false, won=false;
        String message="";
        Arena(){ super(MainActivity.this); setLayerType(View.LAYER_TYPE_SOFTWARE,null); }

        void text(Canvas c,String s,float x,float y,float size,int color){
            p.setColor(color); p.setTextSize(size); p.setTypeface(Typeface.create("sans-serif-bold",Typeface.BOLD)); p.setTextAlign(Paint.Align.CENTER); c.drawText(s,x,y,p);
        }
        void rect(Canvas c,float l,float t,float r,float b,int color,float rad){
            p.setColor(color); c.drawRoundRect(l,t,r,b,rad,rad,p);
        }
        @Override protected void onDraw(Canvas c){
            super.onDraw(c);
            float w=getWidth(), h=getHeight();
            c.drawColor(Color.rgb(13,18,31));
            // Arena floor and center divider
            rect(c,0,h*.48f,w,h*.49f,Color.rgb(48,62,83),2);
            for(int i=0;i<8;i++){ p.setColor(Color.argb(35,120,160,210)); c.drawLine(i*w/8,h*.1f,i*w/8,h*.9f,p); }
            text(c,"EEHIV SHOOTER",w/2,h*.075f,w*.065f,Color.WHITE);
            text(c,"БОТ",w/2,h*.15f,w*.04f,Color.LTGRAY);
            text(c,"Eehiv",botX*w,h*.225f,w*.07f,Color.rgb(255,105,105));
            // Bot character
            p.setColor(Color.rgb(190,55,65)); c.drawCircle(botX*w,h*.29f,w*.075f,p);
            p.setColor(Color.rgb(245,190,160)); c.drawCircle(botX*w,h*.255f,w*.035f,p);
            rect(c,w*.12f,h*.34f,w*.88f,h*.365f,Color.DKGRAY,12);
            rect(c,w*.12f,h*.34f,w*(.12f+.76f*botHp/100f),h*.365f,Color.rgb(235,65,75),12);
            text(c,""+(int)botHp+" HP",w/2,h*.325f,w*.035f,Color.WHITE);

            // Player
            p.setColor(Color.rgb(50,145,240)); c.drawCircle(playerX*w,h*.75f,w*.075f,p);
            p.setColor(Color.rgb(245,195,160)); c.drawCircle(playerX*w,h*.715f,w*.035f,p);
            text(c,"ТЫ",w/2,h*.84f,w*.045f,Color.WHITE);
            rect(c,w*.12f,h*.87f,w*.88f,h*.895f,Color.DKGRAY,12);
            rect(c,w*.12f,h*.87f,w*(.12f+.76f*playerHp/100f),h*.895f,Color.rgb(45,205,125),12);
            text(c,""+(int)playerHp+" HP",w/2,h*.925f,w*.035f,Color.WHITE);
            text(c,"НАЖИМАЙ НА ПОЛЕ, ЧТОБЫ СТРЕЛЯТЬ",w/2,h*.965f,w*.032f,Color.LTGRAY);

            long now=SystemClock.uptimeMillis();
            if(!ended && now-lastBotShot>1050){
                lastBotShot=now;
                playerHp=Math.max(0,playerHp-(7+random.nextInt(9)));
                botX=Math.max(.2f,Math.min(.8f,botX+(random.nextFloat()-.5f)*.18f));
                if(playerHp<=0){ended=true;won=false;message="Eehiv победил!";}
            }
            if(ended){
                rect(c,w*.08f,h*.40f,w*.92f,h*.60f,Color.rgb(25,32,49),24);
                text(c,message,w/2,h*.485f,w*.065f,won?Color.GREEN:Color.RED);
                text(c,"Нажми, чтобы сыграть снова",w/2,h*.54f,w*.038f,Color.WHITE);
            }
            postInvalidateDelayed(80);
        }
        @Override public boolean onTouchEvent(MotionEvent e){
            if(e.getAction()==MotionEvent.ACTION_DOWN){
                float x=e.getX()/getWidth();
                if(ended){playerHp=100;botHp=100;ended=false;message="";lastBotShot=SystemClock.uptimeMillis();return true;}
                playerX=Math.max(.15f,Math.min(.85f,x));
                // A shot hits when the player aims close to the bot.
                if(Math.abs(playerX-botX)<.30f){
                    botHp=Math.max(0,botHp-(18+random.nextInt(13)));
                    if(botHp<=0){ended=true;won=true;message="ПОБЕДА! Eehiv побеждён!";}
                }
                return true;
            }
            return true;
        }
    }
}
