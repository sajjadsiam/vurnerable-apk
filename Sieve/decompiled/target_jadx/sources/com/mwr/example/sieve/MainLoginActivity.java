package com.mwr.example.sieve;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.DialogInterface;
import android.content.Intent;
import android.os.Bundle;
import android.os.RemoteException;
import android.support.v4.view.accessibility.AccessibilityNodeInfoCompat;
import android.util.Log;
import android.view.Menu;
import android.view.MenuItem;
import android.view.View;
import android.widget.Button;
import android.widget.EditText;
import android.widget.TextView;
import com.mwr.example.sieve.AuthServiceConnector;

/* loaded from: classes.dex */
public class MainLoginActivity extends Activity implements AuthServiceConnector.ResponseListener {
    private static final int IS_AUTHENTICATED = 4521387;
    public static final int MAIN_PIN = 2;
    public static final int MAIN_SETTINGS = 3;
    public static final int MAIN_WELCOME = 1;
    private static final int NOT_AUTHENTICATED = 654987;
    private static final int NOT_INITALISED = 923472;
    public static final String PASSWORD = "com.mwr.example.sieve.PASSWORD";
    public static final String PIN = "com.mwr.example.sieve.PIN";
    private static final String TAG = "m_MainLogin";
    EditText entry;
    Button login_button;
    TextView prompt;
    private AuthServiceConnector serviceConnection;
    private int state = NOT_INITALISED;
    private String workingPassword = null;
    private Intent workingIntent = null;

    @Override // com.mwr.example.sieve.AuthServiceConnector.ResponseListener
    public void checkKeyResult(boolean status) {
        if (status) {
            loginSuccessful();
        } else {
            loginFailed();
        }
    }

    @Override // com.mwr.example.sieve.AuthServiceConnector.ResponseListener
    public void checkPinResult(boolean status) {
    }

    @Override // com.mwr.example.sieve.AuthServiceConnector.ResponseListener
    public void connected() throws RemoteException {
        this.serviceConnection.checkFirstLaunch();
    }

    @Override // com.mwr.example.sieve.AuthServiceConnector.ResponseListener
    public void firstLaunchResult(int status) {
        switch (status) {
            case 31:
                initaliseActivity();
                break;
            case AccessibilityNodeInfoCompat.ACTION_LONG_CLICK /* 32 */:
                setPin();
                break;
            case 33:
                welcomeUser();
                break;
        }
    }

    private void initaliseActivity() {
        setContentView(R.layout.activity_main_login);
        this.entry = (EditText) findViewById(R.id.mainlogin_edittext_entry);
        this.login_button = (Button) findViewById(R.id.mainlogin_button_login);
        this.prompt = (TextView) findViewById(R.id.mainlogin_textview_prompt);
    }

    public void login(View view) throws RemoteException {
        this.workingPassword = this.entry.getText().toString();
        Log.d(TAG, "String enetered: " + this.workingPassword);
        this.serviceConnection.checkKey(this.workingPassword);
        this.login_button.setEnabled(false);
    }

    private void loginSuccessful() {
        this.login_button.setEnabled(true);
        Intent intent = new Intent(this, (Class<?>) PWList.class);
        intent.putExtra("com.mwr.example.sieve.KEY", this.workingPassword);
        intent.setFlags(67108864);
        this.state = IS_AUTHENTICATED;
        startActivity(intent);
    }

    private void loginFailed() {
        this.prompt.setText(R.string.error_incorrect_password);
        this.login_button.setEnabled(true);
    }

    @Override // android.app.Activity
    protected void onActivityResult(int requestCode, int resultCode, Intent data) {
        switch (requestCode) {
            case 1:
                if (resultCode == -1) {
                    this.workingIntent = data;
                    break;
                }
                break;
            case 2:
                if (resultCode == -1) {
                    this.workingIntent = data;
                    break;
                }
                break;
        }
    }

    @Override // android.app.Activity
    public void onBackPressed() {
        Intent intent = new Intent("android.intent.action.MAIN");
        intent.addCategory("android.intent.category.HOME");
        startActivity(intent);
    }

    @Override // android.app.Activity
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        this.serviceConnection = new AuthServiceConnector(this);
        this.state = NOT_AUTHENTICATED;
    }

    @Override // android.app.Activity
    public boolean onCreateOptionsMenu(Menu menu) {
        getMenuInflater().inflate(R.menu.activity_main_login, menu);
        return true;
    }

    @Override // android.app.Activity
    public boolean onOptionsItemSelected(MenuItem item) {
        switch (item.getItemId()) {
            case android.R.id.home:
                onBackPressed();
                return true;
            case R.id.menu_settings /* 2131230771 */:
                openSettings();
                return true;
            default:
                return super.onOptionsItemSelected(item);
        }
    }

    @Override // android.app.Activity
    public void onPause() {
        super.onPause();
        unbind();
    }

    @Override // android.app.Activity
    public void onResume() throws RemoteException {
        super.onResume();
        bindService(new Intent(this, (Class<?>) AuthService.class), this.serviceConnection, 1);
        switch (this.state) {
            case NOT_AUTHENTICATED /* 654987 */:
            case NOT_INITALISED /* 923472 */:
                if (this.workingIntent != null) {
                    if (this.workingIntent.getStringExtra(WelcomeActivity.PASS) != null) {
                        this.serviceConnection.setKey(this.workingIntent.getStringExtra(WelcomeActivity.PASS));
                    } else if (this.workingIntent.getStringExtra("com.mwr.example.sieve.PIN") != null) {
                        this.serviceConnection.setPin(this.workingIntent.getStringExtra("com.mwr.example.sieve.PIN"));
                    }
                    this.workingIntent = null;
                    break;
                }
                break;
            case IS_AUTHENTICATED /* 4521387 */:
                startActivity(new Intent(this, (Class<?>) ShortLoginActivity.class).putExtra("com.mwr.example.sieve.PASSWORD", this.workingPassword));
                break;
        }
    }

    @Override // android.app.Activity
    protected void onStart() {
        super.onStart();
        startService(new Intent(this, (Class<?>) AuthService.class));
    }

    private void openSettings() {
        startActivityForResult(new Intent(this, (Class<?>) SettingsActivity.class), 3);
    }

    @Override // com.mwr.example.sieve.AuthServiceConnector.ResponseListener
    public void sendFailed() {
        new AlertDialog.Builder(this).setMessage(R.string.service_error_cantconnect).setTitle("Error").setPositiveButton("OK", new DialogInterface.OnClickListener() { // from class: com.mwr.example.sieve.MainLoginActivity.1
            @Override // android.content.DialogInterface.OnClickListener
            public void onClick(DialogInterface dialog, int which) {
            }
        }).create().show();
    }

    @Override // com.mwr.example.sieve.AuthServiceConnector.ResponseListener
    public void setKeyResult(boolean status) {
        if (!status) {
            sendFailed();
        }
    }

    private void setPin() {
        Intent intent = new Intent(this, (Class<?>) PINActivity.class);
        intent.putExtra("com.mwr.example.sieve.REQUEST", PINActivity.REQUEST_ADD);
        startActivityForResult(intent, 2);
    }

    @Override // com.mwr.example.sieve.AuthServiceConnector.ResponseListener
    public void setPinResult(boolean status) {
        if (!status) {
            sendFailed();
        }
    }

    private void unbind() {
        unbindService(this.serviceConnection);
    }

    private void welcomeUser() {
        startActivityForResult(new Intent(this, (Class<?>) WelcomeActivity.class), 1);
    }
}
