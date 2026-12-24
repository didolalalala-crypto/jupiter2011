package app.didit.morning;

import android.content.Intent;
import android.media.AudioManager;
import android.os.Bundle;
import androidx.activity.EdgeToEdge;
import androidx.activity.OnBackPressedCallback;
import com.getcapacitor.BridgeActivity;

public class MainActivity extends BridgeActivity {

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        registerPlugin(HomePlugin.class);
        keep(getIntent());
        super.onCreate(savedInstanceState);
        setVolumeControlStream(AudioManager.STREAM_MUSIC);          // the volume keys turn the coach up, not the ringer
        EdgeToEdge.enable(this);
        // the web app decides what "back" closes; when there is nothing left to close, DidIt! steps into the background
        getOnBackPressedDispatcher().addCallback(this, new OnBackPressedCallback(true) {
            @Override
            public void handleOnBackPressed() {
                getBridge().getWebView().evaluateJavascript("window.onBack ? onBack() : false", handled -> {
                    if (!"true".equals(handled)) moveTaskToBack(true);
                });
            }
        });
    }

    // a widget can ask for a page; the app picks the wish up when it comes to the front
    private void keep(Intent i) {
        String page = i == null ? null : i.getStringExtra("open");
        if (page != null) Tile.box(this).edit().putString("open", page).commit();
    }

    @Override
    protected void onNewIntent(Intent i) {
        keep(i);
        super.onNewIntent(i);
    }
}
