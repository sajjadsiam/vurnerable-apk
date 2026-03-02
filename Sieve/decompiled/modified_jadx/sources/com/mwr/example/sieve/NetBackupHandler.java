package com.mwr.example.sieve;

import android.os.AsyncTask;
import android.util.Log;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.Socket;
import java.nio.ByteBuffer;
import java.security.KeyManagementException;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.security.cert.CertificateException;
import java.security.cert.X509Certificate;
import javax.net.ssl.KeyManager;
import javax.net.ssl.SSLContext;
import javax.net.ssl.TrustManager;
import javax.net.ssl.X509TrustManager;

/* loaded from: classes.dex */
public class NetBackupHandler {
    public static final int BACKUP_SUCCESS = 459835;
    private static final String END_HEADER = "\r\n\r\n";
    private static final String GET_REQUEST = "GET /Backup.xml HTTP/1.1";
    private static final int NOT_RUNNING = 243652;
    public static final int OPERATION_FAILED = 23485;
    private static final String POST_REQUEST = "POST /Backup.xml HTTP/1.1";
    public static final int RESTORE_SUCCESS = 745745;
    private static final int RUNNING_BACKUP = 2436235;
    private static final int RUNNING_RESTORE = 67456234;
    private static final String TAG = "m_NetBackup";
    private String port;
    private ResultListener rl;
    private String url;
    private int state = NOT_RUNNING;
    private int result = -1;

    public interface ResultListener {
        void onTaskFinish(int i, String str);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public Socket getNewHttpConnection() throws NoSuchAlgorithmException, KeyManagementException {
        TrustManager tm = new X509TrustManager() { // from class: com.mwr.example.sieve.NetBackupHandler.1
            @Override // javax.net.ssl.X509TrustManager
            public void checkClientTrusted(X509Certificate[] chain, String authType) throws CertificateException {
            }

            @Override // javax.net.ssl.X509TrustManager
            public void checkServerTrusted(X509Certificate[] chain, String authType) throws CertificateException {
            }

            @Override // javax.net.ssl.X509TrustManager
            public X509Certificate[] getAcceptedIssuers() {
                return null;
            }
        };
        try {
            SSLContext context = SSLContext.getInstance("TLS");
            context.init(new KeyManager[0], new TrustManager[]{tm}, new SecureRandom());
            return context.getSocketFactory().createSocket(this.url, Integer.parseInt(this.port));
        } catch (Exception e) {
            Log.e(TAG, "ERROR: Socket createion error: " + e.getMessage());
            return null;
        }
    }

    public NetBackupHandler(String iurl, String iport, ResultListener irl) {
        this.url = "localhost";
        this.port = "8000";
        this.url = iurl;
        this.port = iport;
        this.rl = irl;
    }

    public synchronized void performNetBackup(String data) {
        if (this.state == NOT_RUNNING) {
            this.state = RUNNING_BACKUP;
            new NetBackup(this, null).execute(data);
        }
    }

    public synchronized void performNetRestore() {
        Log.i(TAG, "performNetRestore");
        if (this.state == NOT_RUNNING) {
            this.state = RUNNING_RESTORE;
            new NetRestore(this, null).execute(new Void[0]);
        }
    }

    private class NetBackup extends AsyncTask<String, Void, Object> {
        private NetBackup() {
        }

        /* synthetic */ NetBackup(NetBackupHandler netBackupHandler, NetBackup netBackup) {
            this();
        }

        /* JADX INFO: Access modifiers changed from: protected */
        @Override // android.os.AsyncTask
        public Void doInBackground(String... ins) throws IOException {
            OutputStream os = null;
            InputStream is = null;
            byte[] buffer = new byte[4096];
            ByteBuffer bb = ByteBuffer.allocate(4096);
            bb.mark();
            try {
                Socket connection = NetBackupHandler.this.getNewHttpConnection();
                if (connection.isConnected()) {
                    os = connection.getOutputStream();
                    is = connection.getInputStream();
                } else {
                    Log.e(NetBackupHandler.TAG, "Socket is NOT Connected!");
                    NetBackupHandler.this.result = NetBackupHandler.OPERATION_FAILED;
                }
                if (os != null && is != null) {
                    String out = "POST /Backup.xml HTTP/1.1\r\nContent-Length: " + ins[0].length() + NetBackupHandler.END_HEADER + ins[0];
                    os.write(out.getBytes());
                    while (true) {
                        int bytesRead = is.read(buffer);
                        if (bytesRead == -1) {
                            break;
                        }
                        bb.put(buffer, 0, bytesRead);
                    }
                    bb.reset();
                    NetBackupHandler.this.result = NetBackupHandler.BACKUP_SUCCESS;
                } else {
                    Log.e(NetBackupHandler.TAG, "Connection to server failed!");
                    NetBackupHandler.this.result = NetBackupHandler.OPERATION_FAILED;
                }
                connection.close();
                return null;
            } catch (Exception e) {
                Log.e(NetBackupHandler.TAG, "Error during connection: " + e.getMessage());
                return null;
            }
        }

        @Override // android.os.AsyncTask
        protected void onPostExecute(Object out) {
            NetBackupHandler.this.state = NetBackupHandler.NOT_RUNNING;
            NetBackupHandler.this.rl.onTaskFinish(NetBackupHandler.this.result, null);
        }
    }

    private class NetRestore extends AsyncTask<Void, Void, String> {
        private NetRestore() {
        }

        /* synthetic */ NetRestore(NetBackupHandler netBackupHandler, NetRestore netRestore) {
            this();
        }

        /* JADX INFO: Access modifiers changed from: protected */
        @Override // android.os.AsyncTask
        public String doInBackground(Void... arg0) throws IOException {
            Socket connection;
            byte[] buffer = new byte[4096];
            ByteBuffer bb = ByteBuffer.allocate(4096);
            bb.mark();
            try {
                connection = NetBackupHandler.this.getNewHttpConnection();
            } catch (Exception e) {
                Log.e(NetBackupHandler.TAG, "Error during connection: " + e.getMessage());
                NetBackupHandler.this.result = NetBackupHandler.OPERATION_FAILED;
            }
            if (connection.isConnected()) {
                OutputStream os = connection.getOutputStream();
                InputStream is = connection.getInputStream();
                if (os != null) {
                    os.write("GET /Backup.xml HTTP/1.1\r\n\r\n".getBytes());
                    while (true) {
                        int bytesRead = is.read(buffer);
                        if (bytesRead != -1) {
                            bb.put(buffer, 0, bytesRead);
                        } else {
                            bb.reset();
                            String response = new String(bb.array());
                            response.trim();
                            String[] data = response.split(NetBackupHandler.END_HEADER);
                            String out = data[1].split("\u0000")[0];
                            NetBackupHandler.this.result = NetBackupHandler.RESTORE_SUCCESS;
                            return out;
                        }
                    }
                }
                return null;
            }
            Log.e(NetBackupHandler.TAG, "Socket is NOT Connected!");
            NetBackupHandler.this.result = NetBackupHandler.OPERATION_FAILED;
            return null;
        }

        /* JADX INFO: Access modifiers changed from: protected */
        @Override // android.os.AsyncTask
        public void onPostExecute(String out) {
            NetBackupHandler.this.state = NetBackupHandler.NOT_RUNNING;
            NetBackupHandler.this.rl.onTaskFinish(NetBackupHandler.this.result, out);
        }
    }
}
