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
import java.io.InputStream;
import java.util.Calendar;
import org.json.JSONArray;
import org.json.JSONObject;
import org.junit.Before;
import org.junit.Test;
import org.junit.runner.RunWith;
import org.robolectric.RobolectricTestRunner;
import org.robolectric.RuntimeEnvironment;
import org.robolectric.annotation.Config;
import org.robolectric.annotation.GraphicsMode;

/** The widget at every hour. Pictures land in build/widget to be looked at. */
@RunWith(RobolectricTestRunner.class)
@Config(sdk = 35, qualifiers = "xxhdpi")
@GraphicsMode(GraphicsMode.Mode.NATIVE)
public class WidgetTest {

    Context c;

    static Calendar at(int day, int h, int m) { Calendar x = Calendar.getInstance(); x.clear(); x.set(2026, Calendar.DECEMBER, day, h, m); return x; }       // the 24th is a Thursday

    JSONObject state(int... done) throws Exception {
        JSONArray d = new JSONArray(), e = new JSONArray();
        for (int k : done) d.put("2026-12-" + k);
        for (int k = 24; k < 27; k++) e.put(new JSONArray().put(at(k, 11, 0).getTimeInMillis()).put("Water break").put("11:00 AM")).put(new JSONArray().put(at(k, 13, 0).getTimeInMillis()).put("Seated twist").put("1:00 PM")).put(new JSONArray().put(at(k, 21, 30).getTimeInMillis()).put("Prepare tomorrow").put("9:30 PM"));
        return new JSONObject().put("sleep", 1380).put("goal", 5).put("done", d).put("events", e).put("water", new JSONObject().put("day", "2026-12-24").put("ml", 500)).put("unit", "ml").put("plan", "12 steps, 24 min")
            .put("t", new JSONObject().put("about", "{0} of {1} mornings this week").put("raise", "Raise the sun").put("now", "Now").put("rest", "Rest well").put("restSub", "The sun comes back at 6:30 AM").put("free", "That's all for today").put("freeSub", "Enjoy it.").put("add", "Add 250 ml of water").put("point", "."));
    }

    @Before
    public void set() throws Exception {
        c = RuntimeEnvironment.getApplication();
        for (String p : new String[] { "wait", "day", "dusk", "night" }) {
            File f = new File("src/test/art/" + p + ".png");
            if (!f.exists()) continue;
            try (InputStream i = new java.io.FileInputStream(f); FileOutputStream o = new FileOutputStream(HorizonWidget.art(c, p))) { i.transferTo(o); }
        }
    }

    View draw(String name, int w, int h, Calendar now) throws Exception {
        Bundle o = new Bundle();
        o.putInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, w);
        o.putInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, h);
        FrameLayout box = new FrameLayout(c);
        View v = HorizonWidget.views(c, o, now).apply(c, box);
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

    @Test
    public void everyHour() throws Exception {
        HorizonWidget.box(c).edit().putString("state", state(21, 22).toString()).commit();
        View v = draw("1-wait", 340, 160, at(24, 6, 40));
        assertEquals("Raise the sun", text(v, R.id.title));
        assertEquals("12 steps, 24 min", text(v, R.id.sub));
        HorizonWidget.box(c).edit().putString("state", state(21, 22, 24).toString()).commit();
        v = draw("2-day", 340, 160, at(24, 11, 5));
        assertEquals("Water break", text(v, R.id.title));
        assertEquals("Now", text(v, R.id.sub));
        assertEquals("500 ml", text(v, R.id.amount));
        assertEquals("3 of 5 mornings this week", v.findViewById(R.id.scene).getContentDescription());
        assertEquals("Seated twist", text(draw("2b", 340, 160, at(24, 11, 25)), R.id.title));
        assertEquals("Prepare tomorrow", text(draw("3-dusk", 340, 160, at(24, 18, 30)), R.id.title));
        assertEquals("Rest well", text(draw("4-night", 340, 160, at(24, 23, 30)), R.id.title));
        v = draw("5-next-day", 340, 160, at(25, 7, 0));               // not opened since yesterday
        assertEquals("Raise the sun", text(v, R.id.title));
        assertEquals("0 ml", text(v, R.id.amount));
        assertEquals(View.GONE, draw("6-narrow", 200, 170, at(24, 11, 5)).findViewById(R.id.water).getVisibility());
        draw("7-wide", 390, 120, at(24, 11, 5));
        draw("8-tall", 340, 260, at(24, 11, 5));
        // a week starts on Monday, and Sunday's sun does not leak into it
        WidgetState s = WidgetState.at(state(20, 21), at(21, 9, 0), 0);
        assertEquals("1/5", s.week);
        assertEquals(0, s.today);
    }

    @Test
    public void beforeTheFirstOpening() throws Exception {
        View v = draw("0-new", 340, 160, at(24, 9, 0));
        assertEquals("Raise the sun", text(v, R.id.title));
        assertEquals(View.GONE, v.findViewById(R.id.water).getVisibility());
        HorizonWidget.box(c).edit().putString("state", "{broken").commit();
        assertEquals("Raise the sun", text(draw("0-broken", 340, 160, at(24, 9, 0)), R.id.title));
    }

    @Test
    public void aGlassFromTheHomeScreen() throws Exception {
        Calendar now = Calendar.getInstance();
        JSONObject s = state(21);
        s.getJSONObject("water").put("day", WidgetState.key(now));
        HorizonWidget.box(c).edit().putString("state", s.toString()).commit();
        for (int i = 0; i < 2; i++) new HorizonWidget().onReceive(c, new Intent(c, HorizonWidget.class).setAction(HorizonWidget.DRINK));
        assertEquals(2, HorizonWidget.sips(c, now));
        assertEquals("1.0 L", text(draw("9-glass", 340, 160, now), R.id.amount));
        Calendar next = (Calendar) now.clone();
        next.add(Calendar.DAY_OF_MONTH, 1);
        assertEquals(0, HorizonWidget.sips(c, next));
    }
}
