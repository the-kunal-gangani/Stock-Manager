package com.stockmaster;

import android.os.Bundle;
import android.view.View;

import androidx.activity.EdgeToEdge;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;

public class SignupActivity extends AppCompatActivity {

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        EdgeToEdge.enable(this);
        setContentView(R.layout.signup);
        ViewCompat.setOnApplyWindowInsetsListener(findViewById(R.id.main), (v, insets) -> {
            Insets systemBars = insets.getInsets(WindowInsetsCompat.Type.systemBars());
            v.setPadding(systemBars.left, systemBars.top, systemBars.right, systemBars.bottom);
            return insets;
        });

        android.widget.EditText etName = findViewById(R.id.etSignupName);
        android.widget.EditText etContact = findViewById(R.id.etSignupContact);
        android.widget.EditText etEmail = findViewById(R.id.etSignupEmail);
        android.widget.EditText etPassword = findViewById(R.id.etSignupPassword);
        android.widget.EditText etConfirm = findViewById(R.id.etSignupConfirm);
        android.widget.Button btnSignup = findViewById(R.id.btnSignup);

        btnSignup.setOnClickListener(v -> {
            String name = etName.getText().toString().trim();
            String contact = etContact.getText().toString().trim();
            String email = etEmail.getText().toString().trim();
            String password = etPassword.getText().toString().trim();
            String confirm = etConfirm.getText().toString().trim();

            if (android.text.TextUtils.isEmpty(name)) {
                etName.setError("Name is required");
                etName.requestFocus();
                return;
            }
            if (android.text.TextUtils.isEmpty(contact) || contact.length() < 10) {
                etContact.setError("Enter a valid contact number");
                etContact.requestFocus();
                return;
            }
            if (android.text.TextUtils.isEmpty(email) || !android.util.Patterns.EMAIL_ADDRESS.matcher(email).matches()) {
                etEmail.setError("Enter a valid email address");
                etEmail.requestFocus();
                return;
            }
            if (android.text.TextUtils.isEmpty(password) || password.length() < 6) {
                etPassword.setError("Password must be at least 6 characters");
                etPassword.requestFocus();
                return;
            }
            if (!password.equals(confirm)) {
                etConfirm.setError("Passwords do not match");
                etConfirm.requestFocus();
                return;
            }

            android.widget.Toast.makeText(SignupActivity.this, "Account Created Successfully, You can now Login using above entered Credentials", android.widget.Toast.LENGTH_SHORT).show();
            finish();
        });
        android.widget.TextView tvLoginHere = findViewById(R.id.tvLoginHere);
        tvLoginHere.setOnClickListener(v -> {
            finish();
        });
    }
}