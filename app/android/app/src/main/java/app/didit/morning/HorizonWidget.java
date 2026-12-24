package app.didit.morning;

import android.content.Context;
import android.content.Intent;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Path;
import android.graphics.RectF;
import android.os.Bundle;
import android.view.View;
import android.widget.RemoteViews;

/** The person's own horizon: the week, the streak, what comes next, and a glass of water to tap. */
public class HorizonWidget extends Tile {

    @Override
    public void onReceive(Context c, Intent i) {
        super.onReceive(c, i);
        if (DRINK.equals(i.getAction())) { drink(c); refreshAll(c); }
    }

    @Override
    RemoteViews views(Context c, Bundle o, WidgetState s, int frame) {
        if (s == null) return invite(c, o);
        RemoteViews v = new RemoteViews(c.getPackageName(), R.layout.widget_horizon);
        int[] z = size(o, 330, 150);
        v.setImageViewBitmap(R.id.scene, scene(c, s, z[0], z[1]));
        v.setContentDescription(R.id.scene, s.about);
        v.setTextViewText(R.id.title, s.title);
        v.setTextColor(R.id.title, s.light ? INK : 0xFFFFFFFF);
        v.setTextViewText(R.id.sub, s.sub);
        v.setTextColor(R.id.sub, s.light ? 0xFF4A6470 : 0xFFB7CBD2);
        v.setViewVisibility(R.id.water, z[0] < 250 ? View.GONE : View.VISIBLE);
        v.setTextViewText(R.id.amount, s.water);
        v.setContentDescription(R.id.water, s.add);
        v.setInt(R.id.water, "setBackgroundResource", s.light ? R.drawable.widget_pill_day : R.drawable.widget_pill_night);
        v.setOnClickPendingIntent(android.R.id.background, open(c, "bugun"));
        v.setOnClickPendingIntent(R.id.water, send(c, DRINK));
        return v;
    }

    /** The app's own picture of this light, cut to the widget, with the ground rising in front and the week on the sky. */
    static Bitmap scene(Context c, WidgetState s, int wdp, int hdp) {
        Sheet q = new Sheet(c, wdp, hdp);
        float d = q.d, w = q.w, h = q.h, top = h - 62 * d;                       // where the ground starts
        Bitmap b = BitmapFactory.decodeFile(art(c, s.phase).getPath());
        if (b == null) b = BitmapFactory.decodeResource(c.getResources(), R.drawable.widget_start);
        float line = b.getHeight() * .8f, z = Math.max(w / b.getWidth(), (top + 8 * d) / line), y = top + 8 * d - line * z, x = (w - b.getWidth() * z) / 2;
        q.g.drawBitmap(b, null, new RectF(x, y, x + b.getWidth() * z, y + b.getHeight() * z), q.p);

        q.p.setColor(s.light ? 0xFFFFFFFF : s.phase.equals("night") ? 0xFF081A28 : s.phase.equals("dusk") ? 0xFF12222F : 0xFF082430);
        Path hill = new Path();
        hill.moveTo(0, top + 12 * d);
        hill.quadTo(w / 2f, top - 10 * d, w, top + 12 * d);
        hill.lineTo(w, h);
        hill.lineTo(0, h);
        hill.close();
        q.g.drawPath(hill, q.p);

        int ink = s.light ? INK : 0xFFFFFFFF;
        String n = String.valueOf(s.streak);
        float cx = 25.5f * d, cy = 23.5f * d, right = w - 18 * d - q.wide(n, 18, true);
        if (hdp < 135) {                          // little sky left: the trees reach the week, so it gets its own ground
            q.p.setColor(s.light ? 0xC7E4F5F2 : 0x8C08222E);
            q.g.drawRoundRect(new RectF(cx - 14 * d, cy - 13 * d, cx + (6 * 17 + 14) * d, cy + 13 * d), 14 * d, 14 * d, q.p);
            q.g.drawRoundRect(new RectF(right - 36 * d, cy - 14 * d, w - 9 * d, cy + 14 * d), 14 * d, 14 * d, q.p);
        }
        q.week(s, cx, cy, ink, 17);
        q.text(n, right, cy + 6.5f * d, 18, ink, true);
        q.sun(right - 17 * d, cy, 11 * d, s.up);
        return q.out;
    }
}
