package app.didit.morning;

import android.content.Context;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Rect;
import android.graphics.RectF;
import android.os.Bundle;
import android.widget.RemoteViews;

/** Four weeks of sunrises, each one drawn from its own morning, with the streak and the best one so far. */
public class AlbumWidget extends Tile {

    @Override
    RemoteViews views(Context c, Bundle o, WidgetState s, int frame) {
        if (s == null) return invite(c, o);
        RemoteViews v = new RemoteViews(c.getPackageName(), R.layout.widget_plain);
        int[] z = size(o, 330, 290);
        Sheet q = new Sheet(c, z[0], z[1]);
        float d = q.d, pad = 16 * d, top = 50 * d, foot = z[1] < 150 ? 12 * d : 36 * d;
        q.g.drawColor(0xFF0B2C39);
        String n = String.valueOf(s.streak);
        float right = q.w - pad - q.wide(n, 18, true);
        q.text(s.album, pad, 32 * d, Math.min(18, 18 * (right - 40 * d - pad) / Math.max(1, q.wide(s.album, 18, true))), 0xFFFFFFFF, true);
        q.text(n, right, 32 * d, 18, 0xFFFFFFFF, true);
        q.sun(right - 17 * d, 25.5f * d, 11 * d, s.up);

        Bitmap b = BitmapFactory.decodeFile(art(c, "album").getPath());
        if (b != null) {
            // as many of the last weeks as there is room for, the newest at the bottom
            float w = q.w - 2 * pad, k = w / b.getWidth(), row = 120 * k, room = q.h - top - foot;
            int rows = Math.max(1, Math.min(4, (int) ((room + 8 * k) / row)));
            if (rows < 4 && ((rows + 1) * 120 - 8) * k * .72f < room) rows++;          // a little smaller, but one more week
            float high = rows * 120 - 8;
            if (high * k > room) k = room / high;
            float wide = b.getWidth() * k, x = (q.w - wide) / 2;
            q.g.drawBitmap(b, new Rect(0, (int) (b.getHeight() - high), b.getWidth(), b.getHeight()), new RectF(x, top + (room - high * k) / 2, x + wide, top + (room - high * k) / 2 + high * k), q.p);
        }
        if (z[1] >= 150) {
            q.text(s.total, pad, q.h - 15 * d, 14, 0xFFB7CBD2, true);
            q.text(s.best, q.w - pad - q.wide(s.best, 14, true), q.h - 15 * d, 14, 0xFFB7CBD2, true);
        }
        v.setImageViewBitmap(R.id.scene, q.out);
        v.setContentDescription(R.id.scene, s.album + ". " + s.total + ". " + n + " " + s.row + ". " + s.best);
        v.setOnClickPendingIntent(R.id.scene, open(c, "safak"));
        return v;
    }
}
