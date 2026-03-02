package com.mwr.example.sieve;

import android.content.ContentProvider;
import android.content.ContentUris;
import android.content.ContentValues;
import android.content.UriMatcher;
import android.database.Cursor;
import android.database.sqlite.SQLiteQueryBuilder;
import android.net.Uri;

/* loaded from: classes.dex */
public class DBContentProvider extends ContentProvider {
    public static final int KEY = 200;
    public static final int KEY_ID = 230;
    public static final int KEY_PASSWORD = 210;
    public static final int KEY_PIN = 220;
    public static final int PASSWORDS = 100;
    public static final int PASSWORDS_EMAIL = 140;
    public static final int PASSWORDS_ID = 110;
    public static final int PASSWORDS_PASSWORD = 150;
    public static final int PASSWORDS_SERVICE = 120;
    public static final int PASSWORDS_USERNAME = 130;
    PWDBHelper pwdb;
    private UriMatcher sUriMatcher = new UriMatcher(-1);
    public static final Uri PASSWORDS_URI = Uri.parse("content://com.mwr.example.sieve.DBContentProvider/Passwords");
    public static final Uri KEYS_URI = Uri.parse("content://com.mwr.example.sieve.DBContentProvider/Keys");

    @Override // android.content.ContentProvider
    public int delete(Uri in, String selection, String[] selectionArgs) {
        int type = this.sUriMatcher.match(in);
        if (type == 100) {
            int id = this.pwdb.getWritableDatabase().delete(PWTable.TABLE_NAME, selection, selectionArgs);
            return id;
        }
        if (type != 200) {
            return -1;
        }
        int id2 = this.pwdb.getWritableDatabase().delete(PWTable.KEY_TABLE_NAME, selection, selectionArgs);
        return id2;
    }

    @Override // android.content.ContentProvider
    public String getType(Uri arg0) {
        return null;
    }

    @Override // android.content.ContentProvider
    public Uri insert(Uri in, ContentValues values) {
        int type = this.sUriMatcher.match(in);
        long id = -1;
        if (type == 100) {
            id = this.pwdb.getWritableDatabase().insert(PWTable.TABLE_NAME, null, values);
        } else if (type == 200) {
            id = this.pwdb.getWritableDatabase().insert(PWTable.KEY_TABLE_NAME, null, values);
        }
        Uri mReturnUri = ContentUris.withAppendedId(in, id);
        return mReturnUri;
    }

    @Override // android.content.ContentProvider
    public boolean onCreate() {
        this.pwdb = new PWDBHelper(getContext());
        this.sUriMatcher.addURI("com.mwr.example.sieve.DBContentProvider", PWTable.TABLE_NAME, 100);
        this.sUriMatcher.addURI("com.mwr.example.sieve.DBContentProvider", "Keys", KEY);
        return false;
    }

    @Override // android.content.ContentProvider
    public Cursor query(Uri in, String[] projection, String selection, String[] selectionArgs, String sortOrder) {
        int type = this.sUriMatcher.match(in);
        SQLiteQueryBuilder queryBuilder = new SQLiteQueryBuilder();
        if (type >= 100 && type < 200) {
            queryBuilder.setTables(PWTable.TABLE_NAME);
        } else if (type >= 200) {
            queryBuilder.setTables(PWTable.KEY_TABLE_NAME);
        }
        return queryBuilder.query(this.pwdb.getReadableDatabase(), projection, selection, selectionArgs, null, null, sortOrder);
    }

    @Override // android.content.ContentProvider
    public int update(Uri uri, ContentValues values, String selection, String[] selectionArgs) {
        int type = this.sUriMatcher.match(uri);
        if (type == 100) {
            int r = this.pwdb.getWritableDatabase().update(PWTable.TABLE_NAME, values, selection, selectionArgs);
            return r;
        }
        if (type != 200) {
            return -1;
        }
        int r2 = this.pwdb.getWritableDatabase().update(PWTable.KEY_TABLE_NAME, values, selection, selectionArgs);
        return r2;
    }
}
