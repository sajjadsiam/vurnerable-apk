package com.mwr.example.sieve;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.DialogInterface;
import android.content.Intent;
import android.os.Build;
import android.os.Bundle;
import android.view.Menu;
import android.view.MenuItem;
import android.view.View;
import android.widget.AdapterView;
import android.widget.ArrayAdapter;
import android.widget.ListAdapter;
import android.widget.ListView;
import android.widget.TextView;
import java.io.File;
import java.util.ArrayList;
import java.util.List;

/* loaded from: classes.dex */
public class FileSelectActivity extends Activity implements AdapterView.OnItemClickListener {
    public static final String FILE = "com.mwr.example.sieve.FILE";
    private static final String root = "/";
    private TextView currentPath;
    private List<String> item = null;
    private List<String> path = null;
    private ListView pathList;
    private Intent resultIntent;
    private String startingPath;

    @Override // android.app.Activity
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_file_select);
        getActionBar().setDisplayHomeAsUpEnabled(true);
        this.startingPath = getExternalFilesDir(null).getPath();
        this.currentPath = (TextView) findViewById(R.id.fileselect_textview_path);
        this.pathList = (ListView) findViewById(R.id.fileselect_list_path);
        if (Build.VERSION.SDK_INT >= 14) {
            getActionBar().setHomeButtonEnabled(true);
        }
        processDir(this.startingPath);
    }

    @Override // android.app.Activity
    public void onBackPressed() {
        cancel();
    }

    private void processDir(String dir) {
        this.currentPath.setText(dir);
        this.item = new ArrayList();
        this.path = new ArrayList();
        File f = new File(dir);
        File[] files = f.listFiles();
        if (!dir.equals(root)) {
            this.item.add(root);
            this.path.add(root);
            this.item.add("../");
            this.path.add(f.getParent());
        }
        for (File file : files) {
            this.path.add(file.getPath());
            if (file.isDirectory()) {
                this.item.add(String.valueOf(file.getName()) + root);
            } else {
                this.item.add(file.getName());
            }
        }
        ArrayAdapter<String> fileList = new ArrayAdapter<>(this, android.R.layout.simple_list_item_1, this.item);
        this.pathList.setAdapter((ListAdapter) fileList);
        this.pathList.setOnItemClickListener(this);
    }

    private void returnFile(String out) {
        this.resultIntent = new Intent(this, (Class<?>) SettingsActivity.class);
        this.resultIntent.putExtra(FILE, out);
        setResult(-1, this.resultIntent);
        finish();
    }

    @Override // android.app.Activity
    public boolean onCreateOptionsMenu(Menu menu) {
        getMenuInflater().inflate(R.menu.activity_file_select, menu);
        return true;
    }

    @Override // android.app.Activity
    public boolean onOptionsItemSelected(MenuItem item) {
        switch (item.getItemId()) {
            case android.R.id.home:
                cancel();
                return true;
            default:
                return super.onOptionsItemSelected(item);
        }
    }

    @Override // android.widget.AdapterView.OnItemClickListener
    public void onItemClick(AdapterView<?> arg0, View arg1, int pos, long id) {
        File file = new File(this.path.get(pos));
        if (file.isDirectory()) {
            if (file.canRead()) {
                processDir(this.path.get(pos));
                return;
            } else {
                new AlertDialog.Builder(this).setIcon(R.drawable.ic_launcher).setTitle("[" + file.getName() + "] folder can't be read!").setPositiveButton("OK", new DialogInterface.OnClickListener() { // from class: com.mwr.example.sieve.FileSelectActivity.1
                    @Override // android.content.DialogInterface.OnClickListener
                    public void onClick(DialogInterface dialog, int i) {
                    }
                }).show();
                return;
            }
        }
        if (file.toString().endsWith(".xml") || file.toString().endsWith(".XML")) {
            returnFile(file.getAbsolutePath().toString());
        }
    }

    private void cancel() {
        this.resultIntent = new Intent(this, (Class<?>) SettingsActivity.class);
        setResult(0, this.resultIntent);
        finish();
    }
}
