package app.didit.morning;

import android.content.Context;
import android.content.Intent;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.RectF;
import android.os.Bundle;
import android.widget.RemoteViews;

/** A glass with a face. Every tap is a glass of water: it gulps, fills up, and cheers up on the way to the day's goal. */
public class WaterWidget extends Tile {

    @Override
    public void onReceive(Context c, Intent i) {
        super.onReceive(c, i);
        if (DRINK.equals(i.getAction())) { drink(c); play(c, new int[] { 45, 45, 45, 45, 45, 45, 45, 60, 220 }); }
    }

    @Override
    RemoteViews views(Context c, Bundle o, WidgetState s, int frame) {
        if (s == null) return invite(c, o);
        RemoteViews v = new RemoteViews(c.getPackageName(), R.layout.widget_plain);
        int[] z = size(o, 170, 170);
        Sheet q = new Sheet(c, z[0], z[1]);
        float d = q.d;
        q.sky(s.phase, q.h * 1.15f);
        boolean side = z[0] > z[1] * 1.35f;
        float gh = side ? q.h * .8f : q.h * .64f, gw = gh * .74f, x = side ? 20 * d : (q.w - gw) / 2, y = side ? (q.h - gh) / 2 : 10 * d;

        float now = Math.min(1, (float) s.ml / s.goal), was = Math.min(1, Math.max(0, (float) (s.ml - 250) / s.goal)), e = frame < 0 ? 1 : Math.min(1, (frame + 1) / 7f), k = was + (now - was) * e * e * (3 - 2 * e), wob = frame < 0 ? 0 : (float) Math.sin(frame * 1.3) * (1 - e * .6f);
        boolean full = now >= 1 && frame < 0, gulp = frame >= 0 && frame < 7, dark = !s.light;
        q.g.save();
        q.g.scale(1 + wob * .035f, 1 - wob * .035f, x + gw / 2, y + gh);

        // the glass, and the water in it
        Path glass = new Path();
        float in = gw * .13f;
        glass.moveTo(x, y);
        glass.lineTo(x + in * .86f, y + gh - 9 * d);
        glass.quadTo(x + in, y + gh, x + in + 9 * d, y + gh);
        glass.lineTo(x + gw - in - 9 * d, y + gh);
        glass.quadTo(x + gw - in, y + gh, x + gw - in * .86f, y + gh - 9 * d);
        glass.lineTo(x + gw, y);
        glass.close();
        q.p.setColor(dark ? 0x33FFFFFF : 0x73FFFFFF);
        q.g.drawPath(glass, q.p);
        q.g.save();
        q.g.clipPath(glass);
        float level = y + gh - gh * (.05f + .84f * k);
        Path wave = new Path();
        wave.moveTo(x, y + gh);
        for (int i = 0; i <= 24; i++) wave.lineTo(x + gw * i / 24f, level + (float) Math.sin(i * .55 + (frame < 0 ? 0 : frame)) * (2.2f + Math.abs(wob) * 4) * d);
        wave.lineTo(x + gw, y + gh);
        wave.close();
        q.p.setColor(0xFF35A9DC);
        if (s.ml > 0 || frame >= 0) q.g.drawPath(wave, q.p);
        q.p.setColor(0x59FFFFFF);
        for (int i = 0; i < 5; i++) if (level + (14 + i * 17) * d < y + gh - 6 * d) q.g.drawCircle(x + gw * (.3f + (i * .37f) % .45f), level + (14 + i * 17) * d, (2 + i % 3) * d, q.p);
        q.g.restore();
        q.p.setStyle(Paint.Style.STROKE);
        q.p.setStrokeJoin(Paint.Join.ROUND);
        q.p.setStrokeWidth(4.5f * d);
        q.p.setColor(0xFFFFFFFF);
        q.g.drawPath(glass, q.p);

        // its face
        float cx = x + gw / 2, fy = y + gh * .52f, u = gw / 100f;
        boolean onWater = level < fy;
        int ink = dark && !onWater ? 0xFFFFFFFF : INK;
        q.p.setStrokeCap(Paint.Cap.ROUND);
        q.p.setStrokeWidth(4 * u);
        for (int e1 = -1; e1 <= 1; e1 += 2) {
            float ex = cx + e1 * 17 * u;
            if (full || gulp) { q.p.setStyle(Paint.Style.STROKE); q.p.setColor(ink); q.g.drawArc(new RectF(ex - 7 * u, fy - 6 * u, ex + 7 * u, fy + 8 * u), 200, 140, false, q.p); }
            else {
                q.p.setStyle(Paint.Style.FILL);
                q.p.setColor(ink);
                q.g.drawCircle(ex, fy, 5.6f * u, q.p);
                q.p.setColor(ink == INK ? 0xFFFFFFFF : INK);
                q.g.drawCircle(ex + 1.6f * u, fy - 2 * u, 1.9f * u, q.p);
                if (now < .25f) { q.p.setStyle(Paint.Style.STROKE); q.p.setColor(ink); q.p.setStrokeWidth(3 * u); q.g.drawLine(ex - 6 * u * e1, fy - 13 * u, ex + 6 * u * e1, fy - 9.5f * u, q.p); q.p.setStrokeWidth(4 * u); }
            }
        }
        q.p.setStyle(Paint.Style.FILL);
        q.p.setColor(0x80FF7A8A);
        q.g.drawCircle(cx - 27 * u, fy + 10 * u, 5.5f * u, q.p);
        q.g.drawCircle(cx + 27 * u, fy + 10 * u, 5.5f * u, q.p);
        q.p.setColor(ink);
        if (gulp) q.g.drawOval(new RectF(cx - 5 * u, fy + 9 * u, cx + 5 * u, fy + 21 * u), q.p);
        else if (now >= .5f || frame >= 7) { Path m = new Path(); float mw = (full ? 13 : 10) * u; m.moveTo(cx - mw, fy + 11 * u); m.quadTo(cx, fy + (full ? 34 : 27) * u, cx + mw, fy + 11 * u); m.close(); q.g.drawPath(m, q.p); }
        else { q.p.setStyle(Paint.Style.STROKE); float bend = now < .25f ? -5 : 5; Path m = new Path(); m.moveTo(cx - 8 * u, fy + (15 - bend * .4f) * u); m.quadTo(cx, fy + (15 + bend) * u, cx + 8 * u, fy + (15 - bend * .4f) * u); q.g.drawPath(m, q.p); }
        q.p.setStyle(Paint.Style.FILL);
        q.g.restore();
        if (full) for (int i = 0; i < 7; i++) { double a = Math.PI + i * Math.PI / 6; float r = gw * .72f, px = cx + (float) Math.cos(a) * r, py = y + gh * .4f + (float) Math.sin(a) * r * .8f, t = (i % 2 == 0 ? 5 : 3.4f) * d; Path star = new Path(); for (int j = 0; j < 8; j++) { double b = j * Math.PI / 4; float rr = j % 2 == 0 ? t : t * .3f; if (j == 0) star.moveTo(px + rr, py); else star.lineTo(px + (float) Math.cos(b) * rr, py + (float) Math.sin(b) * rr); } star.close(); q.p.setColor(i % 3 == 0 ? 0xFFFFFFFF : SUN); q.g.drawPath(star, q.p); }

        int words = s.light ? INK : 0xFFFFFFFF;
        if (side) {
            float tx = x + gw + 20 * d;
            q.text(s.water, tx, q.h / 2 + 2 * d, 26, words, true);
            q.text(s.toGo, tx, q.h / 2 + 23 * d, 15, words, false);
        } else {
            q.text(s.water, (q.w - q.wide(s.water, 21, true)) / 2, q.h - 27 * d, 21, words, true);
            q.text(s.toGo, (q.w - q.wide(s.toGo, 13, false)) / 2, q.h - 11 * d, 13, words, false);
        }
        v.setImageViewBitmap(R.id.scene, q.out);
        v.setContentDescription(R.id.scene, s.water + ". " + s.toGo + ". " + s.add);
        v.setOnClickPendingIntent(R.id.scene, send(c, DRINK));
        return v;
    }
}
