package app.didit.morning;

import java.util.Calendar;
import java.util.Locale;
import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

/** What the home screen shows at one moment, worked out from the last record the app handed over. */
class WidgetState {

    static final int MINUTE = 60000;
    String phase = "wait", title, sub = "", water = "", add = "", week = "", about = "";
    boolean[] days = new boolean[7];
    int today;
    boolean light;
    long next;                                    // when the picture or the words change on their own

    static String key(Calendar c) {
        return String.format(Locale.US, "%04d-%02d-%02d", c.get(Calendar.YEAR), c.get(Calendar.MONTH) + 1, c.get(Calendar.DAY_OF_MONTH));
    }

    static WidgetState at(JSONObject s, Calendar now, int sips) throws JSONException {
        WidgetState w = new WidgetState();
        JSONObject t = s.getJSONObject("t");
        String key = key(now);
        int m = now.get(Calendar.HOUR_OF_DAY) * 60 + now.get(Calendar.MINUTE), sleep = s.optInt("sleep", 1380);
        if (sleep < 720) sleep += 1440;

        w.today = (now.get(Calendar.DAY_OF_WEEK) + 5) % 7;
        JSONArray done = s.getJSONArray("done");
        boolean up = false;
        int n = 0;
        for (int i = 0; i < 7; i++) {
            Calendar d = (Calendar) now.clone();
            d.add(Calendar.DAY_OF_MONTH, i - w.today);
            for (int k = 0; k < done.length(); k++) if (key(d).equals(done.getString(k))) w.days[i] = true;
            if (w.days[i]) n++;
        }
        up = w.days[w.today];
        w.week = n + "/" + s.optInt("goal", 5);
        w.about = t.getString("about").replace("{0}", String.valueOf(n)).replace("{1}", String.valueOf(s.optInt("goal", 5)));

        if (!up && m >= 240 && m < 780) w.phase = "wait";
        else if (m < 240 || m >= sleep - 30) w.phase = "night";
        else w.phase = m < 1050 ? "day" : "dusk";
        w.light = w.phase.equals("day");

        long at = now.getTimeInMillis();
        if (w.phase.equals("wait")) {
            w.title = t.getString("raise");
            w.sub = s.optString("plan");
        } else {
            JSONArray e = s.getJSONArray("events");
            for (int i = 0; i < e.length() && w.title == null; i++) {
                JSONArray x = e.getJSONArray(i);
                long when = x.getLong(0);
                Calendar d = (Calendar) now.clone();
                d.setTimeInMillis(when);
                if (when < at - 20L * MINUTE || !key(d).equals(key)) continue;
                w.title = x.getString(1);
                w.sub = when <= at ? t.getString("now") : x.getString(2);
                w.next = when <= at ? when + 20L * MINUTE : when;
            }
            if (w.title == null) {
                w.title = t.getString(w.phase.equals("night") ? "rest" : "free");
                w.sub = t.getString(w.phase.equals("night") ? "restSub" : "freeSub");
            }
        }
        // the light itself changes at these times of day
        for (int b : new int[] { 240, 780, 1050, Math.min(sleep - 30, 1440), 1440 }) if (b > m) {
            long c = at + (b - m) * (long) MINUTE;
            if (w.next == 0 || c < w.next) w.next = c;
            break;
        }

        JSONObject g = s.getJSONObject("water");
        int ml = (key.equals(g.optString("day")) ? g.optInt("ml") : 0) + sips * 250;
        boolean oz = "oz".equals(s.optString("unit"));
        w.water = oz ? Math.round(ml / 29.5735f) + " oz" : ml < 1000 ? ml + " ml" : String.format(Locale.US, "%.1f L", ml / 1000f).replace(".", t.optString("point", "."));
        w.add = t.getString("add");
        return w;
    }
}
