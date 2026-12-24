package app.didit.morning;

import static org.junit.Assert.*;

import android.appwidget.AppWidgetManager;
import android.content.Context;
import android.content.Intent;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.os.Bundle;
import android.view.View;
import android.widget.FrameLayout;
import android.widget.TextView;
import java.io.File;
import java.io.FileOutputStream;
import java.nio.file.Files;
import java.util.Calendar;
import java.util.HashSet;
import java.util.Set;
import org.json.JSONArray;
import org.json.JSONObject;
import org.junit.Before;
import org.junit.Test;
import org.junit.runner.RunWith;
import org.robolectric.RobolectricTestRunner;
import org.robolectric.RuntimeEnvironment;
import org.robolectric.annotation.Config;
import org.robolectric.annotation.GraphicsMode;

/**
 * The four widgets at every hour, with a record and pictures the app itself made (src/test/art). What they look like lands in build/widget.
 * In the record it is Thursday, December 24, 2026; every morning since November 21 is done but four.
 */
@RunWith(RobolectricTestRunner.class)
@Config(sdk = 35, qualifiers = "xxhdpi")
@GraphicsMode(GraphicsMode.Mode.NATIVE)
public class WidgetTest {

    Context c;
    static final Tile HORIZON = new HorizonWidget(), COACH = new CoachWidget(), WATER = new WaterWidget(), ALBUM = new AlbumWidget();

    static Calendar at(int day, int h, int m) { Calendar x = Calendar.getInstance(); x.clear(); x.set(2026, Calendar.DECEMBER, day, h, m); return x; }

    static String read(String f) throws Exception { return new String(Files.readAllBytes(new File("src/test/art/" + f).toPath()), "UTF-8"); }

    static JSONObject state(String ui) throws Exception { return new JSONObject(read("state-" + ui + ".json")); }

    /** The same record as it was before this morning. */
    static JSONObject before() throws Exception { JSONObject s = state("en"); JSONArray a = s.getJSONArray("all"), b = new JSONArray(); for (int i = 0; i < a.length(); i++) if (!a.getString(i).equals("2026-12-24")) b.put(a.getString(i)); return s.put("all", b); }

    @Before
    public void set() throws Exception { c = RuntimeEnvironment.getApplication(); pictures("en"); }

    void pictures(String ui) throws Exception {
        for (File f : new File("src/test/art").listFiles((d, n) -> n.endsWith(".png") && n.startsWith("tr-") == ui.equals("tr"))) Files.copy(f.toPath(), Tile.art(c, f.getName().replace("tr-", "").replace(".png", "")).toPath(), java.nio.file.StandardCopyOption.REPLACE_EXISTING);
    }

    View draw(Tile t, String name, int w, int h, WidgetState s, int frame) throws Exception {
        Bundle o = new Bundle();
        o.putInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, w);
        o.putInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, h);
        FrameLayout box = new FrameLayout(c);
        View v = t.views(c, o, s, frame).apply(c, box);
        box.addView(v);
        float d = c.getResources().getDisplayMetrics().density;
        int W = Math.round(w * d), H = Math.round(h * d);
        box.measure(View.MeasureSpec.makeMeasureSpec(W, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(H, View.MeasureSpec.EXACTLY));
        box.layout(0, 0, W, H);
        Bitmap b = Bitmap.createBitmap(W, H, Bitmap.Config.ARGB_8888);
        box.draw(new Canvas(b));
        new File("build/widget").mkdirs();
        try (FileOutputStream f = new FileOutputStream("build/widget/" + name + ".png")) { b.compress(Bitmap.CompressFormat.PNG, 100, f); }
        return v;
    }

    static String text(View v, int id) { return ((TextView) v.findViewById(id)).getText().toString(); }

    static WidgetState when(JSONObject s, Calendar now, int sips) throws Exception { return WidgetState.at(s, now, sips, 0); }

    @Test
    public void horizon() throws Exception {
        View v = draw(HORIZON, "horizon-1-wait", 340, 160, when(before(), at(24, 6, 40), 0), -1);
        assertEquals("Raise the sun", text(v, R.id.title));
        v = draw(HORIZON, "horizon-2-day", 340, 160, when(state("en"), at(24, 11, 5), 0), -1);
        assertEquals("Now", text(v, R.id.sub));
        assertEquals("750 ml", text(v, R.id.amount));
        assertTrue(v.findViewById(R.id.scene).getContentDescription().toString().startsWith("4 of 5 mornings this week. "));
        draw(HORIZON, "horizon-3-dusk", 340, 160, when(state("en"), at(24, 18, 30), 0), -1);
        assertEquals("Rest well", text(draw(HORIZON, "horizon-4-night", 340, 160, when(state("en"), at(24, 23, 30), 0), -1), R.id.title));
        v = draw(HORIZON, "horizon-5-next-day", 340, 160, when(state("en"), at(25, 7, 0), 0), -1);               // not opened since yesterday
        assertEquals("Raise the sun", text(v, R.id.title));
        assertEquals("0 ml", text(v, R.id.amount));
        assertEquals(View.GONE, draw(HORIZON, "horizon-6-narrow", 200, 170, when(state("en"), at(24, 11, 5), 0), -1).findViewById(R.id.water).getVisibility());
        draw(HORIZON, "horizon-7-flat", 390, 120, when(state("en"), at(24, 11, 5), 0), -1);
    }

    @Test
    public void coach() throws Exception {
        WidgetState s = when(before(), at(24, 6, 40), 0);
        assertEquals("ask", s.mood);
        View v = draw(COACH, "coach-1-wait", 340, 170, s, -1);
        assertEquals(s.line, text(v, R.id.line));
        assertFalse(s.line.isEmpty());
        s = when(state("en"), at(24, 11, 5), 0);
        assertEquals("joy", s.mood);
        draw(COACH, "coach-2-day", 340, 170, s, -1);
        draw(COACH, "coach-3-wink", 340, 170, s, 1);
        assertEquals("sleep", when(state("en"), at(24, 23, 30), 0).mood);
        draw(COACH, "coach-4-night", 340, 170, when(state("en"), at(24, 23, 30), 0), -1);
        assertEquals(View.GONE, draw(COACH, "coach-5-small", 170, 170, s, -1).findViewById(R.id.talk).getVisibility());
        draw(COACH, "coach-6-flat", 380, 112, s, -1);
        // another tap, another line; another hour, another line
        assertNotEquals(WidgetState.at(state("en"), at(24, 11, 5), 0, 0).line, WidgetState.at(state("en"), at(24, 11, 5), 0, 1).line);
        assertNotEquals(WidgetState.at(state("en"), at(24, 11, 5), 0, 0).line, WidgetState.at(state("en"), at(24, 12, 5), 0, 0).line);
        // the third day off would end it: in the afternoon the coach worries, and then it is over
        JSONObject r = before();
        WidgetState late = when(r, at(26, 15, 0), 0);
        assertTrue(late.risk);
        assertEquals("worry", late.mood);
        draw(COACH, "coach-7-worry", 340, 170, late, -1);
        late = when(r, at(27, 15, 0), 0);
        assertEquals(0, late.streak);
        draw(COACH, "coach-8-none", 170, 170, late, -1);
        pictures("tr");
        draw(COACH, "coach-9-tr", 340, 170, when(state("tr"), at(24, 11, 5), 0), -1);
        draw(COACH, "coach-9-tr-small", 170, 170, when(state("tr"), at(24, 18, 5), 0), -1);
    }

    @Test
    public void water() throws Exception {
        JSONObject s = state("en");
        int goal = s.getInt("goalMl");
        s.getJSONObject("water").put("ml", 0);
        assertEquals("Thirsty…", when(s, at(24, 11, 5), 0).toGo);
        draw(WATER, "water-1-empty", 170, 170, when(s, at(24, 9, 5), 0), -1);
        draw(WATER, "water-2-some", 170, 170, when(s, at(24, 11, 5), 3), -1);
        draw(WATER, "water-3-gulp", 170, 170, when(s, at(24, 11, 5), 4), 3);
        draw(WATER, "water-4-more", 170, 170, when(s, at(24, 18, 5), 6), -1);
        WidgetState full = when(s, at(24, 21, 5), (goal + 249) / 250);
        assertEquals("Full!", full.toGo);
        draw(WATER, "water-5-full", 170, 170, full, -1);
        draw(WATER, "water-6-wide", 340, 160, when(s, at(24, 11, 5), 5), -1);
        pictures("tr");
        draw(WATER, "water-7-tr", 170, 170, when(state("tr"), at(24, 23, 5), 2), -1);
    }

    @Test
    public void album() throws Exception {
        draw(ALBUM, "album-1", 340, 290, when(state("en"), at(24, 11, 5), 0), -1);
        draw(ALBUM, "album-2-low", 340, 170, when(state("en"), at(24, 11, 5), 0), -1);
        draw(ALBUM, "album-3-flat", 340, 120, when(state("en"), at(24, 11, 5), 0), -1);
        pictures("tr");
        draw(ALBUM, "album-4-tr", 200, 200, when(state("tr"), at(24, 11, 5), 0), -1);
    }

    @Test
    public void streaksAgreeWithTheApp() throws Exception {
        JSONArray all = new JSONArray(read("streaks.json"));
        for (int i = 0; i < all.length(); i++) {
            JSONObject x = all.getJSONObject(i);
            Set<String> done = new HashSet<>();
            for (int k = 0; k < x.getJSONArray("done").length(); k++) done.add(x.getJSONArray("done").getString(k));
            boolean up = done.contains("2026-12-24");
            int n = WidgetState.run(done, at(up ? 24 : 23, 11, 0), x.getInt("free"));
            assertEquals("case " + i, x.getInt("streak"), n);
            assertEquals("risk " + i, x.getBoolean("risk"), !up && n > 0 && WidgetState.run(done, at(24, 11, 0), x.getInt("free")) == 0);
        }
    }

    @Test
    public void beforeTheFirstOpening() throws Exception {
        for (Tile t : Tile.ALL) draw(t, "new-" + t.getClass().getSimpleName(), 170, 170, null, -1);
        assertNull(Tile.state(c, at(24, 9, 0)));
        Tile.box(c).edit().putString("state", "{broken").commit();
        assertNull(Tile.state(c, at(24, 9, 0)));
    }

    @Test
    public void aGlassFromTheHomeScreen() throws Exception {
        Calendar now = Calendar.getInstance(), next = (Calendar) now.clone();
        next.add(Calendar.DAY_OF_MONTH, 1);
        for (int i = 0; i < 2; i++) new HorizonWidget().onReceive(c, new Intent(c, HorizonWidget.class).setAction(Tile.DRINK));
        assertEquals(2, Tile.sips(c, now));
        assertEquals(0, Tile.sips(c, next));
        JSONObject s = state("en");
        s.getJSONObject("water").put("day", WidgetState.key(now)).put("ml", 500);
        Tile.box(c).edit().putString("state", s.toString()).commit();
        assertEquals("1.0 L", Tile.state(c, now).water);
    }
}
