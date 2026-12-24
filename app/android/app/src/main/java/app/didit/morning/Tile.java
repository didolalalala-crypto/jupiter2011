package app.didit.morning;

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Canvas;
import android.graphics.LinearGradient;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.RectF;
import android.graphics.Shader;
import android.graphics.Typeface;
import android.os.Bundle;
import android.widget.RemoteViews;
import java.io.File;
import java.util.Calendar;
import org.json.JSONObject;

/** What the four widgets share: the record, the clock, the pictures, and how a tap travels. */
abstract class Tile extends AppWidgetProvider {

    static final String TICK = "app.didit.morning.TICK", DRINK = "app.didit.morning.DRINK", MORE = "app.didit.morning.MORE";
    static final int INK = 0xFF07222D, SUN = 0xFFFFC71F;
    static final Tile[] ALL = { new HorizonWidget(), new CoachWidget(), new WaterWidget(), new AlbumWidget() };

    /** Builds one widget. frame counts the steps of a small animation after a tap, -1 when nothing moves. */
    abstract RemoteViews views(Context c, Bundle size, WidgetState s, int frame);

    static SharedPreferences box(Context c) { return c.getSharedPreferences("widget", Context.MODE_PRIVATE); }

    static File art(Context c, String name) { return new File(c.getFilesDir(), "widget-" + name + ".png"); }

    int[] ids(Context c) { return AppWidgetManager.getInstance(c).getAppWidgetIds(new ComponentName(c, getClass())); }

    static int placed(Context c) { int n = 0; for (Tile t : ALL) n += t.ids(c).length; return n; }

    static void refreshAll(Context c) { for (Tile t : ALL) t.refresh(c, -1); }

    void refresh(Context c, int frame) {
        int[] ids = ids(c);
        if (ids.length == 0) return;
        AppWidgetManager m = AppWidgetManager.getInstance(c);
        WidgetState s = state(c, Calendar.getInstance());
        for (int id : ids) m.updateAppWidget(id, views(c, m.getAppWidgetOptions(id), s, frame));
        AlarmManager a = (AlarmManager) c.getSystemService(Context.ALARM_SERVICE);
        if (frame < 0 && a != null && s != null && s.next > 0) a.set(AlarmManager.RTC, s.next + 1000, send(c, TICK));
    }

    /** Null until the app has been opened once. */
    static WidgetState state(Context c, Calendar now) {
        SharedPreferences p = box(c);
        String json = p.getString("state", null);
        try { return json == null ? null : WidgetState.at(new JSONObject(json), now, sips(c, now), p.getInt("taps", 0)); } catch (Exception e) { return null; }
    }

    /** Glasses tapped here that the app has not counted yet. They belong to one day only. */
    static int sips(Context c, Calendar now) {
        SharedPreferences p = box(c);
        return WidgetState.key(now).equals(p.getString("sipDay", "")) ? p.getInt("sips", 0) : 0;
    }

    static void drink(Context c) {
        Calendar now = Calendar.getInstance();
        box(c).edit().putInt("sips", sips(c, now) + 1).putString("sipDay", WidgetState.key(now)).commit();
    }

    @Override
    public void onUpdate(Context c, AppWidgetManager m, int[] ids) { refresh(c, -1); }

    @Override
    public void onAppWidgetOptionsChanged(Context c, AppWidgetManager m, int id, Bundle o) { m.updateAppWidget(id, views(c, o, state(c, Calendar.getInstance()), -1)); }

    @Override
    public void onReceive(Context c, Intent i) {
        super.onReceive(c, i);
        if (TICK.equals(i.getAction())) refresh(c, -1);
    }

    /** Plays a few pictures after a tap, then comes to rest. pause[k] is how long picture k stays, in ms. */
    void play(Context c, int[] pause) {
        PendingResult r = goAsync();
        new Thread(() -> {
            try {
                for (int k = 0; k < pause.length; k++) { refresh(c, k); Thread.sleep(pause[k]); }
            } catch (InterruptedException ignored) {
            } finally {
                refreshAll(c);
                if (r != null) r.finish();
            }
        }).start();
    }

    PendingIntent send(Context c, String action) {
        return PendingIntent.getBroadcast(c, (getClass().getName() + action).hashCode(), new Intent(c, getClass()).setAction(action), PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    }

    /** Opens the app, at one of its pages if named. */
    static PendingIntent open(Context c, String page) {
        return PendingIntent.getActivity(c, page.hashCode(), new Intent(c, MainActivity.class).setAction("open." + page).putExtra("open", page), PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    }

    // ---- drawing

    static int[] size(Bundle o, int w, int h) {
        int a = o == null ? 0 : o.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH), b = o == null ? 0 : o.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT);
        return new int[] { a < 40 ? w : a, b < 40 ? h : b };
    }

    /** One canvas in the widget's shape; d is how many pixels a dp has on it. */
    static class Sheet {
        final float d, w, h;
        final Bitmap out;
        final Canvas g;
        final Paint p = new Paint(Paint.ANTI_ALIAS_FLAG | Paint.FILTER_BITMAP_FLAG);

        Sheet(Context c, int wdp, int hdp) {
            d = Math.min(c.getResources().getDisplayMetrics().density, 1000f / Math.max(wdp, hdp));
            w = Math.round(wdp * d);
            h = Math.round(hdp * d);
            out = Bitmap.createBitmap((int) w, (int) h, Bitmap.Config.ARGB_8888);
            g = new Canvas(out);
            Path cut = new Path();
            cut.addRoundRect(new RectF(0, 0, w, h), 24 * d, 24 * d, Path.Direction.CW);
            g.clipPath(cut);
        }

        void sky(String phase, float to) {
            int[] c = phase.equals("day") ? new int[] { 0xFF3FABDF, 0xFF9AD7F4, 0xFFE4F5F2 } : phase.equals("dusk") ? new int[] { 0xFF27476B, 0xFFD86F6B, 0xFFFFB27C } : phase.equals("night") ? new int[] { 0xFF07182A, 0xFF10304A, 0xFF23506A } : new int[] { 0xFF14485A, 0xFF6F8A86, 0xFFF0A07C };
            p.setShader(new LinearGradient(0, 0, 0, to, c, new float[] { 0, .62f, 1 }, Shader.TileMode.CLAMP));
            g.drawRect(0, 0, w, h, p);
            p.setShader(null);
            if (phase.equals("night") || phase.equals("wait")) for (int i = 0; i < 46; i++) { p.setColor(0xFFFFFFFF); p.setAlpha(40 + (i * 53) % 120); g.drawCircle((i * 137.5f * d) % w, ((i * i * 7.3f + i * 31) * d) % (to * .8f), (.6f + (i % 3) * .35f) * d, p); }
            p.setAlpha(255);
        }

        void text(String s, float x, float y, float size, int color, boolean bold) {
            p.setStyle(Paint.Style.FILL);
            p.setColor(color);
            p.setTypeface(Typeface.create("sans-serif-medium", bold ? Typeface.BOLD : Typeface.NORMAL));
            p.setTextSize(size * d);
            g.drawText(s, x, y, p);
        }

        float wide(String s, float size, boolean bold) {
            p.setTypeface(Typeface.create("sans-serif-medium", bold ? Typeface.BOLD : Typeface.NORMAL));
            p.setTextSize(size * d);
            return p.measureText(s);
        }

        /** The streak's own little sun: full once today is in, open until then. */
        void sun(float x, float y, float r, boolean on) {
            p.setColor(SUN);
            p.setStyle(Paint.Style.STROKE);
            p.setStrokeCap(Paint.Cap.ROUND);
            p.setStrokeWidth(r * .24f);
            for (int i = 0; i < 8; i++) { double a = i * Math.PI / 4; g.drawLine(x + (float) Math.cos(a) * r * .88f, y + (float) Math.sin(a) * r * .88f, x + (float) Math.cos(a) * r * 1.12f, y + (float) Math.sin(a) * r * 1.12f, p); }
            if (on) p.setStyle(Paint.Style.FILL_AND_STROKE);
            g.drawCircle(x, y, r * .55f, p);
            p.setStyle(Paint.Style.FILL);
        }

        void week(WidgetState s, float x, float y, int ink, float step) {
            float r = 5.5f * d;
            for (int i = 0; i < 7; i++, x += step * d) {
                p.setStyle(s.days[i] ? Paint.Style.FILL : Paint.Style.STROKE);
                p.setStrokeWidth((i == s.today ? 2.2f : 1.6f) * d);
                p.setColor(s.days[i] ? SUN : ink);
                p.setAlpha(s.days[i] || i == s.today ? 255 : 115);
                g.drawCircle(x, y, s.days[i] ? r : r - d, p);
            }
            p.setStyle(Paint.Style.FILL);
            p.setAlpha(255);
        }

        /** A picture the app drew, standing on y and as tall as asked. False if it is not there yet. */
        boolean stand(Context c, String name, float x, float y, float tall) {
            Bitmap b = BitmapFactory.decodeFile(art(c, name).getPath());
            if (b == null) return false;
            g.drawBitmap(b, null, new RectF(x, y - tall, x + tall * b.getWidth() / b.getHeight(), y), p);
            return true;
        }
    }

    /** Before the first opening every widget is an invitation. */
    static RemoteViews invite(Context c, Bundle o) {
        RemoteViews v = new RemoteViews(c.getPackageName(), R.layout.widget_plain);
        int[] z = size(o, 170, 170);
        Sheet q = new Sheet(c, z[0], z[1]);
        Bitmap b = BitmapFactory.decodeResource(c.getResources(), R.drawable.widget_start);
        float top = q.h - 50 * q.d, k = Math.max(q.w / b.getWidth(), (top + 8 * q.d) / (b.getHeight() * .8f)), y = top + 8 * q.d - b.getHeight() * .8f * k, x = -b.getWidth() * k * .1f;
        if (b.getWidth() * k + x < q.w) x = q.w - b.getWidth() * k;
        q.g.drawBitmap(b, null, new RectF(x, y, x + b.getWidth() * k, y + b.getHeight() * k), q.p);
        q.p.setColor(0xFF082430);
        q.g.drawRect(0, top, q.w, q.h, q.p);
        q.text(c.getString(R.string.widget_begin), 16 * q.d, q.h - 20 * q.d, Math.min(15, 15 * (z[0] - 32) * q.d / Math.max(1, q.wide(c.getString(R.string.widget_begin), 15, true))), 0xFFFFFFFF, true);
        v.setImageViewBitmap(R.id.scene, q.out);
        v.setContentDescription(R.id.scene, c.getString(R.string.widget_begin));
        v.setOnClickPendingIntent(R.id.scene, open(c, "bugun"));
        return v;
    }
}
