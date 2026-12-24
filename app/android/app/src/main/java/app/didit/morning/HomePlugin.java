package app.didit.morning;

import android.app.Activity;
import android.appwidget.AppWidgetManager;
import android.content.ComponentName;
import android.content.Context;
import android.media.AudioManager;
import android.content.Intent;
import android.net.Uri;
import android.util.Base64;
import androidx.activity.result.ActivityResult;
import com.getcapacitor.JSObject;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.ActivityCallback;
import com.getcapacitor.annotation.CapacitorPlugin;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.io.OutputStream;
import java.nio.charset.StandardCharsets;
import java.util.Iterator;

/** The few things DidIt! needs from the phone itself: a file saved where the person says, and the widget. */
@CapacitorPlugin(name = "Home")
public class HomePlugin extends Plugin {

    private File waiting() { return new File(getContext().getCacheDir(), "save.tmp"); }

    // how loud the phone plays media, 0 to 1: at 0 nobody hears a coach
    @PluginMethod
    public void volume(PluginCall call) {
        AudioManager a = (AudioManager) getContext().getSystemService(Context.AUDIO_SERVICE);
        JSObject r = new JSObject();
        r.put("level", a.getStreamVolume(AudioManager.STREAM_MUSIC) / (double) Math.max(1, a.getStreamMaxVolume(AudioManager.STREAM_MUSIC)));
        call.resolve(r);
    }

    @PluginMethod
    public void saveFile(PluginCall call) {
        String data = call.getString("data");
        if (data == null) { call.reject("no data"); return; }
        try (OutputStream o = new FileOutputStream(waiting())) { o.write(data.getBytes(StandardCharsets.UTF_8)); } catch (Exception e) { call.reject("not written"); return; }
        call.getData().remove("data");                // Android keeps the call while its own window is open, and it has little room
        Intent i = new Intent(Intent.ACTION_CREATE_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType(call.getString("type", "application/json")).putExtra(Intent.EXTRA_TITLE, call.getString("name", "didit.json"));
        try { startActivityForResult(call, i, "saved"); } catch (Exception e) { call.reject("no file window"); }
    }

    @ActivityCallback
    private void saved(PluginCall call, ActivityResult r) {
        if (call == null) return;
        Uri to = r.getResultCode() == Activity.RESULT_OK && r.getData() != null ? r.getData().getData() : null;
        if (to == null) { waiting().delete(); call.resolve(new JSObject().put("saved", false)); return; }
        try (InputStream in = new FileInputStream(waiting()); OutputStream out = getContext().getContentResolver().openOutputStream(to, "wt")) {
            byte[] b = new byte[16384];
            for (int n; (n = in.read(b)) > 0; ) out.write(b, 0, n);
        } catch (Exception e) { call.reject("not written"); return; }
        waiting().delete();
        call.resolve(new JSObject().put("saved", true));
    }

    /** The record the widget lives on. Answers whether it still needs its pictures. */
    @PluginMethod
    public void widget(PluginCall call) {
        Context c = getContext();
        Tile.box(c).edit().putString("state", call.getString("state")).commit();
        Tile.refreshAll(c);
        call.resolve(new JSObject().put("need", !call.getString("art", "").equals(Tile.box(c).getString("art", null))).put("placed", Tile.placed(c)));
    }

    @PluginMethod
    public void art(PluginCall call) {
        Context c = getContext();
        JSObject p = call.getObject("pictures");
        try {
            for (Iterator<String> k = p.keys(); k.hasNext(); ) {
                String phase = k.next();
                if (!phase.matches("wait|day|dusk|night|album|coach-(ask|joy|wink|worry|sleep)") || p.getString(phase).isEmpty()) continue;
                try (OutputStream o = new FileOutputStream(Tile.art(c, phase))) { o.write(Base64.decode(p.getString(phase), Base64.DEFAULT)); }
            }
        } catch (Exception e) { call.reject("not written"); return; }
        Tile.box(c).edit().putString("art", call.getString("art")).commit();
        Tile.refreshAll(c);
        call.resolve();
    }

    /** Glasses tapped on the home screen and the page a widget asked for, handed over once. */
    @PluginMethod
    public void taken(PluginCall call) {
        Context c = getContext();
        String day = Tile.box(c).getString("sipDay", "");
        String page = Tile.box(c).getString("open", "");
        int n = Tile.box(c).getInt("sips", 0);
        Tile.box(c).edit().remove("sipDay").remove("sips").remove("open").commit();
        call.resolve(new JSObject().put("day", day).put("glasses", n).put("open", page));
    }

    @PluginMethod
    public void pin(PluginCall call) {
        String name = call.getString("widget", "HorizonWidget");
        Class<?> kind = HorizonWidget.class;
        for (Tile t : Tile.ALL) if (t.getClass().getSimpleName().equals(name)) kind = t.getClass();
        AppWidgetManager m = AppWidgetManager.getInstance(getContext());
        call.resolve(new JSObject().put("asked", m.isRequestPinAppWidgetSupported() && m.requestPinAppWidget(new ComponentName(getContext(), kind), null, null)));
    }
}
