package com.mwr.example.sieve;

import android.app.Service;
import android.content.Intent;
import android.os.Bundle;
import android.os.Handler;
import android.os.HandlerThread;
import android.os.IBinder;
import android.os.Looper;
import android.os.Message;
import android.os.Messenger;
import android.os.RemoteException;
import android.util.Log;

/* loaded from: classes.dex */
public class CryptoService extends Service {
    public static final String KEY = "com.mwr.example.sieve.KEY";
    public static final int MSG_DECRYPT = 13476;
    public static final int MSG_ENCRYPT = 3452;
    public static final String PASSWORD = "com.mwr.example.sieve.PASSWORD";
    public static final String RESULT = "com.mwr.example.sieve.RESULT";
    public static final String STRING = "com.mwr.example.sieve.STRING";
    private static final String TAG = "m_CryptoService";
    private Messenger responseHandler;
    private Messenger serviceHandler;
    private Looper serviceLooper;

    private native String runNDKdecrypt(String str, byte[] bArr);

    private native byte[] runNDKencrypt(String str, String str2);

    static {
        System.loadLibrary("encrypt");
        System.loadLibrary("decrypt");
    }

    @Override // android.app.Service
    public void onCreate() {
        HandlerThread thread = new HandlerThread(TAG, 10);
        thread.start();
        this.serviceLooper = thread.getLooper();
        this.serviceHandler = new Messenger(new MessageHandler(this.serviceLooper));
    }

    @Override // android.app.Service
    public IBinder onBind(Intent arg0) {
        return this.serviceHandler.getBinder();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public byte[] encrypt(String key, String string) {
        byte[] out = (byte[]) null;
        try {
            byte[] out2 = runNDKencrypt(key, string);
            return out2;
        } catch (Exception e) {
            Log.e(TAG, "ERROR: Error during encrytion: " + e.getMessage());
            return out;
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public String decrypt(String key, byte[] string) {
        try {
            String out = runNDKdecrypt(key, string);
            return out;
        } catch (Exception e) {
            Log.e(TAG, "ERROR: Error during decrytion: " + e.getMessage());
            return null;
        }
    }

    private final class MessageHandler extends Handler {
        public MessageHandler(Looper looper) {
            super(looper);
        }

        @Override // android.os.Handler
        public void handleMessage(Message msg) throws RemoteException {
            CryptoService.this.responseHandler = msg.replyTo;
            Bundle recievedBundle = (Bundle) msg.obj;
            switch (msg.what) {
                case CryptoService.MSG_ENCRYPT /* 3452 */:
                    String recievedKey = recievedBundle.getString("com.mwr.example.sieve.KEY");
                    String recievedString = recievedBundle.getString("com.mwr.example.sieve.STRING");
                    byte[] encryptedString = CryptoService.this.encrypt(recievedKey, recievedString);
                    recievedBundle.putByteArray(CryptoService.RESULT, encryptedString);
                    sendResponseMessage(9, 91, msg.arg1, recievedBundle);
                    break;
                case CryptoService.MSG_DECRYPT /* 13476 */:
                    String recievedKey2 = recievedBundle.getString("com.mwr.example.sieve.KEY");
                    byte[] recievedData = recievedBundle.getByteArray("com.mwr.example.sieve.PASSWORD");
                    String decryptedString = CryptoService.this.decrypt(recievedKey2, recievedData);
                    recievedBundle.putString(CryptoService.RESULT, decryptedString);
                    sendResponseMessage(9, 92, msg.arg1, recievedBundle);
                    break;
                default:
                    Log.e(CryptoService.TAG, "Error: unrecognized command: " + msg.what);
                    sendUnrecognizedMessage();
                    break;
            }
            super.handleMessage(msg);
        }

        private void sendResponseMessage(int command, int arg1, int arg2, Bundle bundle) throws RemoteException {
            try {
                Message msg = Message.obtain(null, command, arg1, arg2);
                if (bundle != null) {
                    msg.setData(bundle);
                }
                CryptoService.this.responseHandler.send(msg);
            } catch (RemoteException e) {
                Log.e(CryptoService.TAG, "Unable to send message: " + command);
            }
        }

        private void sendUnrecognizedMessage() throws RemoteException {
            Message msg = Message.obtain(null, 111111, null);
            try {
                CryptoService.this.responseHandler.send(msg);
            } catch (RemoteException e) {
            }
        }
    }
}
