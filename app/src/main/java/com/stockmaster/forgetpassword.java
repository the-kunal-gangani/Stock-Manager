package com.stockmaster;

import android.os.Bundle;

import androidx.activity.EdgeToEdge;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;

public class forgetpassword extends AppCompatActivity {

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        EdgeToEdge.enable(this);
        setContentView(R.layout.forgetpassword);
        ViewCompat.setOnApplyWindowInsetsListener(findViewById(R.id.main), (v, insets) -> {
            Insets systemBars = insets.getInsets(WindowInsetsCompat.Type.systemBars());
            v.setPadding(systemBars.left, systemBars.top, systemBars.right, systemBars.bottom);
            return insets;
        });

        android.widget.EditText etEmail = findViewById(R.id.etForgotEmail);
        android.widget.EditText etNewPassword = findViewById(R.id.etForgotNewPassword);
        android.widget.EditText etConfirm = findViewById(R.id.etForgotConfirm);
        android.widget.Button btnForgot = findViewById(R.id.btnForgot);

        btnForgot.setOnClickListener(v -> {
            String email = etEmail.getText().toString().trim();
            String password = etNewPassword.getText().toString().trim();
            String confirm = etConfirm.getText().toString().trim();

            if (android.text.TextUtils.isEmpty(email) || !android.util.Patterns.EMAIL_ADDRESS.matcher(email).matches()) {
                etEmail.setError("Enter a valid email address");
                etEmail.requestFocus();
                return;
            }
            if (android.text.TextUtils.isEmpty(password) || password.length() < 6) {
                etNewPassword.setError("Password must be at least 6 characters");
                etNewPassword.requestFocus();
                return;
            }
            if (!password.equals(confirm)) {
                etConfirm.setError("Passwords do not match");
                etConfirm.requestFocus();
                return;
            }

            android.widget.Toast.makeText(forgetpassword.this, "Password Successfully changed, You can now login with a new password", android.widget.Toast.LENGTH_SHORT).show();
            finish();
        });
    }
}