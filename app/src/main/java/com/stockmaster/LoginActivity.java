package com.stockmaster;

import android.os.Bundle;

import androidx.activity.EdgeToEdge;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;

public class LoginActivity extends AppCompatActivity {

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        androidx.core.splashscreen.SplashScreen.installSplashScreen(this);
        super.onCreate(savedInstanceState);
        EdgeToEdge.enable(this);

        setContentView(R.layout.login);

        ViewCompat.setOnApplyWindowInsetsListener(findViewById(R.id.main), (v, insets) -> {
            Insets systemBars = insets.getInsets(WindowInsetsCompat.Type.systemBars());
            v.setPadding(systemBars.left, systemBars.top, systemBars.right, systemBars.bottom);
            return insets;
        });

        android.widget.EditText etEmail = findViewById(R.id.etLoginEmail);
        android.widget.EditText etPassword = findViewById(R.id.etLoginPassword);
        android.widget.Button btnLogin = findViewById(R.id.btnLogin);

        btnLogin.setOnClickListener(v -> {
            String email = etEmail.getText().toString().trim();
            String password = etPassword.getText().toString().trim();

            if (android.text.TextUtils.isEmpty(email)) {
                etEmail.setError("Email is required");
                etEmail.requestFocus();
                return;
            }
            if (!android.util.Patterns.EMAIL_ADDRESS.matcher(email).matches()) {
                etEmail.setError("Enter a valid email address");
                etEmail.requestFocus();
                return;
            }
            if (android.text.TextUtils.isEmpty(password)) {
                etPassword.setError("Password is required");
                etPassword.requestFocus();
                return;
            }
            if (password.length() < 6) {
                etPassword.setError("Password must be at least 6 characters");
                etPassword.requestFocus();
                return;
            }

            android.widget.Toast.makeText(LoginActivity.this, "Login Successful", android.widget.Toast.LENGTH_SHORT).show();
            android.content.Intent intent = new android.content.Intent(LoginActivity.this, mainscreen.class);
            startActivity(intent);
            finish();
        });

            android.widget.TextView tvForgotPassword = findViewById(R.id.tvForgotPassword);
            tvForgotPassword.setOnClickListener(v2 -> {
                android.content.Intent intent = new android.content.Intent(LoginActivity.this, forgetpassword.class);
                startActivity(intent);
            });

            android.widget.TextView tvCreateNewOne = findViewById(R.id.tvCreateNewOne);
            tvCreateNewOne.setOnClickListener(v3 -> {
                android.content.Intent intent = new android.content.Intent(LoginActivity.this, SignupActivity.class);
                startActivity(intent);
            });
        }
    }