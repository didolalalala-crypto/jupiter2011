package app.didit.morning;

import android.content.Context;
import android.content.Intent;
import android.graphics.Path;
import android.os.Bundle;
import android.view.View;
import android.widget.RemoteViews;

/** The coach looks out of the home screen: in the mood of the hour, wearing what the streak has won, with something to say. A tap gets a wink and another line. */
public class CoachWidget extends Tile {

    @Override
    public void onReceive(Context c, Intent i) {
        super.onReceive(c, i);
        if (!MORE.equals(i.getAction())) return;
        box(c).edit().putInt("taps", (box(c).getInt("taps", 0) + 1) % 10000).commit();
        play(c, new int[] { 90, 170, 90, 1500 });
    }

    @Override
    RemoteViews views(Context c, Bundle o, WidgetState s, int frame) {
        if (s == null) return invite(c, o);
        RemoteViews v = new RemoteViews(c.getPackageName(), R.layout.widget_coach);
        int[] z = size(o, 170, 170);
        boolean wide = z[0] >= 250, flat = z[1] < 130;
        Sheet q = new Sheet(c, z[0], z[1]);
        float d = q.d;
        q.sky(s.phase, q.h);

        String mood = frame < 0 ? s.mood : frame == 1 ? "wink" : "joy";
        float hop = frame == 0 || frame == 2 ? 5 * d : frame == 1 ? 9 * d : 0, tall = wide ? Math.min(q.h * 1.02f, q.w * .44f / .837f) : q.h * .8f, across = tall * .837f, x = wide ? 2 * d : q.w - across * .93f;
        q.p.setColor(s.phase.equals("night") ? 0xFFF3F1E2 : s.phase.equals("day") ? SUN : 0xFFFF8A66);
        q.p.setAlpha(s.phase.equals("night") ? 210 : 255);
        q.g.drawCircle(x + across / 2, q.h - tall * .42f, tall * .4f, q.p);
        q.p.setAlpha(255);
        q.stand(c, "coach-" + mood, x, q.h - hop + (hop > 0 ? 9 * d : 0), tall + (hop > 0 ? 9 * d : 0));

        int ink = s.light ? INK : 0xFFFFFFFF;
        String n = String.valueOf(s.streak);
        if (wide) {
            float left = x + across + 2 * d, top = flat ? 0 : 40 * d, mid = top + (q.h - top) / 2 - (flat ? 0 : 3 * d);
            if (!flat) {
                q.sun(left + 14 * d, 25 * d, 12 * d, s.up);
                String t = s.streak > 0 ? n + " " + s.row : s.first;
                q.text(t, left + 32 * d, 31 * d, Math.min(17, 17 * (q.w - left - 44 * d) / Math.max(1, q.wide(t, 17, true))), ink, true);
            }
            Path tail = new Path();
            tail.moveTo(left - 7 * d, mid + 7 * d);
            tail.lineTo(left + 8 * d, mid - 8 * d);
            tail.lineTo(left + 8 * d, mid + 8 * d);
            tail.close();
            q.p.setColor(0xFFFFFFFF);
            q.g.drawPath(tail, q.p);
            float k = c.getResources().getDisplayMetrics().density / d;
            v.setViewPadding(R.id.talk, Math.round((left + 4 * d) * k), Math.round((flat ? 8 * d : top) * k), Math.round(14 * d * k), Math.round((flat ? 8 * d : 6 * d) * k));
            v.setTextViewText(R.id.line, s.line);
            v.setInt(R.id.line, "setMaxLines", flat ? 3 : z[1] < 165 ? 4 : 7);
            v.setContentDescription(R.id.line, s.coach + ": " + s.line);
            v.setOnClickPendingIntent(R.id.line, send(c, MORE));
        } else if (s.streak > 0) {
            float big = Math.min(z[1] * .3f, 54);
            if (n.length() > 2) big *= .8f;
            q.text(n, 14 * d, (14 + big * .78f) * d, big, ink, true);
            q.text(s.row, 16 * d, (14 + big * .78f + 18) * d, 13, ink, true);
        } else {
            q.sun(30 * d, 30 * d, 14 * d, false);
            q.text(s.first, 14 * d, 66 * d, Math.min(14, 14 * (q.w - across * .62f - 14 * d) / Math.max(1, q.wide(s.first, 14, true))), ink, true);
        }
        v.setViewVisibility(R.id.talk, wide ? View.VISIBLE : View.GONE);
        v.setImageViewBitmap(R.id.scene, q.out);
        v.setContentDescription(R.id.scene, s.coach + ". " + (s.streak > 0 ? n + " " + s.row : s.first));
        v.setOnClickPendingIntent(R.id.scene, open(c, "bugun"));
        return v;
    }
}
