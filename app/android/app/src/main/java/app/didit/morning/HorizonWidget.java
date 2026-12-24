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
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.RectF;
import android.graphics.Typeface;
import android.os.Bundle;
import android.view.View;
import android.widget.RemoteViews;
import java.io.File;
import java.util.Calendar;
import org.json.JSONObject;

/** The person's own horizon on the home screen: the week, what comes next, and a glass of water to tap. */
public class HorizonWidget extends AppWidgetProvider {

    static final String DRINK = "app.didit.morning.DRINK", TICK = "app.didit.morning.TICK";

    static SharedPreferences box(Context c) { return c.getSharedPreferences("widget", Context.MODE_PRIVATE); }

    static File art(Context c, String phase) { return new File(c.getFilesDir(), "widget-" + phase + ".png"); }

    static int[] ids(Context c) { return AppWidgetManager.getInstance(c).getAppWidgetIds(new ComponentName(c, HorizonWidget.class)); }

    static void refresh(Context c) {
        AppWidgetManager m = AppWidgetManager.getInstance(c);
        for (int id : ids(c)) m.updateAppWidget(id, views(c, m.getAppWidgetOptions(id), Calendar.getInstance()));
    }

    /** Glasses tapped here that the app has not counted yet. They belong to one day only. */
    static int sips(Context c, Calendar now) {
        SharedPreferences p = box(c);
        return WidgetState.key(now).equals(p.getString("sipDay", "")) ? p.getInt("sips", 0) : 0;
    }

    @Override
    public void onUpdate(Context c, AppWidgetManager m, int[] ids) { refresh(c); }

    @Override
    public void onAppWidgetOptionsChanged(Context c, AppWidgetManager m, int id, Bundle o) { m.updateAppWidget(id, views(c, o, Calendar.getInstance())); }

    @Override
    public void onReceive(Context c, Intent i) {
        super.onReceive(c, i);
        if (DRINK.equals(i.getAction())) {
            Calendar now = Calendar.getInstance();
            int n = sips(c, now) + 1;
            box(c).edit().putString("sipDay", WidgetState.key(now)).putInt("sips", n).commit();
            refresh(c);
        } else if (TICK.equals(i.getAction())) refresh(c);
    }

    private static PendingIntent send(Context c, String action) {
        return PendingIntent.getBroadcast(c, action.hashCode(), new Intent(c, HorizonWidget.class).setAction(action), PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    }

    static RemoteViews views(Context c, Bundle o, Calendar now) {
        RemoteViews v = new RemoteViews(c.getPackageName(), R.layout.widget_horizon);
        WidgetState s = null;
        String json = box(c).getString("state", null);
        try { if (json != null) s = WidgetState.at(new JSONObject(json), now, sips(c, now)); } catch (Exception e) { s = null; }
        boolean fresh = s == null;
        if (fresh) {
            s = new WidgetState();
            s.title = c.getString(R.string.widget_raise);
            s.sub = c.getString(R.string.widget_begin);
        }

        int w = o == null ? 0 : o.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH), h = o == null ? 0 : o.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT);
        if (w < 40) w = 330;
        if (h < 40) h = 150;
        v.setImageViewBitmap(R.id.scene, scene(c, s, w, h, fresh));
        v.setContentDescription(R.id.scene, fresh ? c.getString(R.string.widget_about) : s.about);

        int ink = s.light ? 0xFF07222D : 0xFFFFFFFF, dim = s.light ? 0xFF4A6470 : 0xFFB7CBD2;
        v.setTextViewText(R.id.title, s.title);
        v.setTextColor(R.id.title, ink);
        v.setTextViewText(R.id.sub, s.sub);
        v.setTextColor(R.id.sub, dim);
        v.setViewVisibility(R.id.water, fresh || w < 250 ? View.GONE : View.VISIBLE);
        v.setTextViewText(R.id.amount, s.water);
        v.setContentDescription(R.id.water, s.add);
        v.setInt(R.id.water, "setBackgroundResource", s.light ? R.drawable.widget_pill_day : R.drawable.widget_pill_night);
        v.setOnClickPendingIntent(android.R.id.background, PendingIntent.getActivity(c, 0, new Intent(c, MainActivity.class), PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE));
        v.setOnClickPendingIntent(R.id.water, send(c, DRINK));

        AlarmManager a = (AlarmManager) c.getSystemService(Context.ALARM_SERVICE);
        if (a != null && s.next > 0) a.set(AlarmManager.RTC, s.next + 1000, send(c, TICK));
        return v;
    }

    /** The app's own picture of this light, cut to the widget, with the ground rising in front and the week on the sky. */
    static Bitmap scene(Context c, WidgetState s, int wdp, int hdp, boolean fresh) {
        float d = Math.min(c.getResources().getDisplayMetrics().density, 1100f / wdp);
        int w = Math.round(wdp * d), h = Math.round(hdp * d);
        Bitmap out = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888);
        Canvas g = new Canvas(out);
        Paint p = new Paint(Paint.ANTI_ALIAS_FLAG | Paint.FILTER_BITMAP_FLAG);
        Path cut = new Path();
        cut.addRoundRect(new RectF(0, 0, w, h), 24 * d, 24 * d, Path.Direction.CW);
        g.clipPath(cut);

        float top = h - 62 * d;                       // where the ground starts
        Bitmap b = fresh ? null : BitmapFactory.decodeFile(art(c, s.phase).getPath());
        if (b == null) b = BitmapFactory.decodeResource(c.getResources(), R.drawable.widget_start);
        float line = b.getHeight() * .8f, z = Math.max((float) w / b.getWidth(), (top + 8 * d) / line), y = top + 8 * d - line * z, x = (w - b.getWidth() * z) / 2;
        g.drawBitmap(b, null, new RectF(x, y, x + b.getWidth() * z, y + b.getHeight() * z), p);

        p.setColor(s.light ? 0xFFFFFFFF : s.phase.equals("night") ? 0xFF081A28 : s.phase.equals("dusk") ? 0xFF12222F : 0xFF082430);
        Path hill = new Path();
        hill.moveTo(0, top + 12 * d);
        hill.quadTo(w / 2f, top - 10 * d, w, top + 12 * d);
        hill.lineTo(w, h);
        hill.lineTo(0, h);
        hill.close();
        g.drawPath(hill, p);

        if (!fresh) {
            int sky = s.light ? 0xFF07222D : 0xFFFFFFFF;
            float r = 5.5f * d, cx = 20 * d + r, cy = 18 * d + r;
            if (hdp < 135) {                          // little sky left: the trees reach the week, so it gets its own ground
                p.setColor(s.light ? 0xB3E4F5F2 : 0x8C08222E);
                g.drawRoundRect(new RectF(cx - r - 8 * d, cy - r - 6 * d, cx + 6 * 17 * d + r + 34 * d, cy + r + 6 * d), 14 * d, 14 * d, p);
            }
            for (int i = 0; i < 7; i++, cx += 17 * d) {
                p.setStyle(s.days[i] ? Paint.Style.FILL : Paint.Style.STROKE);
                p.setStrokeWidth((i == s.today ? 2.2f : 1.6f) * d);
                p.setColor(s.days[i] ? 0xFFFFC71F : sky);
                p.setAlpha(s.days[i] || i == s.today ? 255 : 115);
                g.drawCircle(cx, cy, s.days[i] ? r : r - d, p);
            }
            p.setStyle(Paint.Style.FILL);
            p.setColor(sky);
            p.setTypeface(Typeface.create("sans-serif-medium", Typeface.BOLD));
            p.setTextSize(14 * d);
            g.drawText(s.week, cx, cy + 5 * d, p);
        }
        return out;
    }
}
