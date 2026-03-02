package com.mwr.example.sieve;

import android.app.Activity;
import android.content.Intent;
import android.os.Build;
import android.os.Bundle;
import android.view.Menu;
import android.view.MenuItem;
import android.view.View;
import android.widget.EditText;
import android.widget.TextView;
import java.util.regex.Pattern;

/* loaded from: classes.dex */
public class PINActivity extends Activity {
    public static final String PIN = "com.mwr.example.sieve.PIN";
    public static final String REQUEST = "com.mwr.example.sieve.REQUEST";
    public static final int REQUEST_ADD = 432987;
    public static final int REQUEST_EDIT = 92635;
    private String currentPIN = null;
    private EditText entryOne;
    private EditText entryThree;
    private EditText entryTwo;
    private TextView prompt;
    private int requestCode;
    Intent resultIntent;

    @Override // android.app.Activity
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_pin);
        this.entryOne = (EditText) findViewById(R.id.pinentry_edittext_pin);
        this.entryTwo = (EditText) findViewById(R.id.pinentry_edittext_pinagain);
        this.entryThree = (EditText) findViewById(R.id.pinentry_edittext_pinold);
        this.prompt = (TextView) findViewById(R.id.pinentry_textview_prompt);
        Intent requestIntent = getIntent();
        this.requestCode = requestIntent.getIntExtra("com.mwr.example.sieve.REQUEST", 0);
        switch (this.requestCode) {
            case REQUEST_EDIT /* 92635 */:
                this.currentPIN = requestIntent.getStringExtra("com.mwr.example.sieve.PIN");
                break;
            case REQUEST_ADD /* 432987 */:
                TextView tv = (TextView) findViewById(R.id.text_view_pin_password_old);
                tv.setVisibility(4);
                EditText et = (EditText) findViewById(R.id.pinentry_edittext_pinold);
                et.setVisibility(4);
                break;
        }
        if (Build.VERSION.SDK_INT >= 14) {
            getActionBar().setHomeButtonEnabled(true);
        }
    }

    @Override // android.app.Activity
    public void onBackPressed() {
        cancel();
    }

    @Override // android.app.Activity
    public boolean onCreateOptionsMenu(Menu menu) {
        getMenuInflater().inflate(R.menu.activity_pin, menu);
        return true;
    }

    @Override // android.app.Activity
    public boolean onOptionsItemSelected(MenuItem item) {
        switch (item.getItemId()) {
            case android.R.id.home:
                onBackPressed();
                return true;
            default:
                return super.onOptionsItemSelected(item);
        }
    }

    public void submit(View view) {
        switch (this.requestCode) {
            case REQUEST_EDIT /* 92635 */:
                submitEdit();
                break;
            case REQUEST_ADD /* 432987 */:
                submitEntry();
                break;
        }
    }

    private void submitEdit() {
        String one = this.entryOne.getText().toString();
        String two = this.entryTwo.getText().toString();
        String three = this.entryThree.getText().toString();
        Pattern p = Pattern.compile("[^0-9]");
        boolean hasSpecialChar = p.matcher(one).find();
        if (three.equals(this.currentPIN)) {
            if (one.length() == 4) {
                if (!hasSpecialChar) {
                    if (one.equals(two)) {
                        this.resultIntent = new Intent(this, (Class<?>) MainLoginActivity.class);
                        this.resultIntent.putExtra("com.mwr.example.sieve.PIN", one);
                        setResult(-1, this.resultIntent);
                        finish();
                        return;
                    }
                    this.prompt.setText(R.string.text_view_pin_dontmatch);
                    return;
                }
                this.prompt.setText(R.string.text_view_pin_notstandard);
                return;
            }
            this.prompt.setText(R.string.text_view_pin_tooshort);
            return;
        }
        this.prompt.setText(R.string.text_view_pin_notold);
    }

    private void submitEntry() {
        String one = this.entryOne.getText().toString();
        String two = this.entryTwo.getText().toString();
        Pattern p = Pattern.compile("[^0-9]");
        boolean hasSpecialChar = p.matcher(one).find();
        if (one.length() == 4) {
            if (!hasSpecialChar) {
                if (one.equals(two)) {
                    this.resultIntent = new Intent(this, (Class<?>) MainLoginActivity.class);
                    this.resultIntent.putExtra("com.mwr.example.sieve.PIN", one);
                    setResult(-1, this.resultIntent);
                    finish();
                    return;
                }
                this.prompt.setText(R.string.text_view_pin_dontmatch);
                return;
            }
            this.prompt.setText(R.string.text_view_pin_notstandard);
            return;
        }
        this.prompt.setText(R.string.text_view_pin_tooshort);
    }

    private void cancel() {
        this.resultIntent = new Intent(this, (Class<?>) MainLoginActivity.class);
        setResult(0, this.resultIntent);
        finish();
    }
}
