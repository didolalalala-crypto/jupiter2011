package app.didit.morning;

import java.util.Calendar;
import java.util.HashSet;
import java.util.Locale;
import java.util.Set;
import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

/** What the home screen shows at one moment, worked out from the last record the app handed over. */
class WidgetState {

    static final int MINUTE = 60000;
    String phase = "wait", title, sub = "", water = "", add = "", week = "", about = "", mood = "ask", line = "", toGo = "", coach = "";
    String row = "", first = "", best = "", album = "", total = "", full = "", empty = "";
    boolean[] days = new boolean[7];
    int today, streak, ml, goal = 2000;
    boolean light, up, risk;
    long next;                                    // when the picture or the words change on their own

    static String key(Calendar c) {
        return String.format(Locale.US, "%04d-%02d-%02d", c.get(Calendar.YEAR), c.get(Calendar.MONTH) + 1, c.get(Calendar.DAY_OF_MONTH));
    }

    /** Mornings in a row by the person's own promise; the same rule as countRun() in tan/js/streak.js. */
    static int run(Set<String> done, Calendar from, int free) {
        Calendar d = (Calendar) from.clone();
        int n = 0;
        boolean[] miss = new boolean[800];
        for (int i = 0; i < 800; i++, d.add(Calendar.DAY_OF_MONTH, -1)) {
            if (done.contains(key(d))) { n++; continue; }
            miss[i] = true;
            int off = 0;
            for (int k = Math.max(0, i - 6); k <= i; k++) if (miss[k]) off++;
            if (off > free) break;
        }
        return n;
    }

    private static String fill(String s, Object a) { return s.replace("{0}", String.valueOf(a)); }

    private static String amount(int ml, boolean oz, String point) {
        return oz ? Math.round(ml / 29.5735f) + " oz" : ml < 1000 ? ml + " ml" : String.format(Locale.US, "%.1f L", ml / 1000f).replace(".", point);
    }

    static WidgetState at(JSONObject s, Calendar now, int sips, int taps) throws JSONException {
        WidgetState w = new WidgetState();
        JSONObject t = s.getJSONObject("t");
        String key = key(now);
        int hour = now.get(Calendar.HOUR_OF_DAY), m = hour * 60 + now.get(Calendar.MINUTE), sleep = s.optInt("sleep", 1380), promise = s.optInt("goal", 5);
        if (sleep < 720) sleep += 1440;

        Set<String> done = new HashSet<>();
        JSONArray all = s.getJSONArray("all");
        for (int i = 0; i < all.length(); i++) done.add(all.getString(i));
        w.up = done.contains(key);
        w.today = (now.get(Calendar.DAY_OF_WEEK) + 5) % 7;
        int n = 0;
        for (int i = 0; i < 7; i++) {
            Calendar d = (Calendar) now.clone();
            d.add(Calendar.DAY_OF_MONTH, i - w.today);
            w.days[i] = done.contains(key(d));
            if (w.days[i]) n++;
        }
        w.week = n + "/" + promise;
        Calendar yesterday = (Calendar) now.clone();
        yesterday.add(Calendar.DAY_OF_MONTH, -1);
        int free = s.optInt("free", 7 - promise);
        w.streak = run(done, w.up ? now : yesterday, free);
        w.risk = !w.up && w.streak > 0 && run(done, now, free) == 0;
        w.row = t.getString("row");
        w.first = t.getString("first");
        w.best = fill(t.getString("bestT"), Math.max(w.streak, s.optInt("best")));
        w.total = fill(t.getString("mornings"), all.length());
        w.album = t.getString("album");
        w.full = t.getString("full");
        w.empty = t.getString("empty");
        w.coach = s.optString("coach");
        w.about = t.getString("about").replace("{0}", String.valueOf(n)).replace("{1}", String.valueOf(promise)) + ". " + w.streak + " " + w.row;

        if (!w.up && m >= 240 && m < 780) w.phase = "wait";
        else if (m < 240 || m >= sleep - 30) w.phase = "night";
        else w.phase = m < 1050 ? "day" : "dusk";
        w.light = w.phase.equals("day");
        w.mood = w.phase.equals("night") ? "sleep" : w.up ? "joy" : w.risk && !w.phase.equals("wait") ? "worry" : "ask";

        JSONObject say = s.getJSONObject("say");
        JSONArray words = say.getJSONArray(w.phase.equals("night") ? "night" : w.risk ? "risk" : w.phase.equals("wait") ? "ask" : w.phase.equals("dusk") ? "dusk" : "day");
        if (words.length() > 0) w.line = words.getString((hour + now.get(Calendar.DAY_OF_YEAR) * 5 + taps) % words.length());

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
        // the light changes at these times of day, and the coach has something new to say every hour
        for (int b : new int[] { (hour + 1) * 60, 240, 780, 1050, Math.min(sleep - 30, 1440), 1440 }) if (b > m) {
            long c = at + (b - m) * (long) MINUTE;
            if (w.next == 0 || c < w.next) w.next = c;
        }

        JSONObject g = s.getJSONObject("water");
        boolean oz = "oz".equals(s.optString("unit"));
        w.ml = (key.equals(g.optString("day")) ? g.optInt("ml") : 0) + sips * 250;
        w.goal = Math.max(250, s.optInt("goalMl", 2000));
        w.water = amount(w.ml, oz, t.optString("point", "."));
        w.toGo = w.ml >= w.goal ? w.full : w.ml == 0 ? w.empty : fill(t.getString("left"), amount(w.goal - w.ml, oz, t.optString("point", ".")));
        w.add = t.getString("add");
        return w;
    }
}
