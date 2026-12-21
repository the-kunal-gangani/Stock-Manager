package com.stockmaster;

import android.os.Bundle;
import android.text.Editable;
import android.text.TextWatcher;
import android.view.View;
import android.widget.ProgressBar;
import android.widget.TextView;
import android.widget.Toast;

import androidx.activity.EdgeToEdge;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;

import com.google.android.material.snackbar.Snackbar;
import com.google.android.material.textfield.TextInputEditText;
import com.google.android.material.textfield.TextInputLayout;

public class SignupActivity extends AppCompatActivity {

    private TextInputLayout nameLayout;
    private TextInputLayout emailLayout;
    private TextInputLayout passwordLayout;
    private TextInputLayout confirmLayout;
    private TextInputEditText nameInput;
    private TextInputEditText emailInput;
    private TextInputEditText passwordInput;
    private TextInputEditText confirmInput;
    private com.google.android.material.button.MaterialButton signupButton;
    private ProgressBar signupProgress;
    private boolean isSubmitting;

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

        nameLayout = findViewById(R.id.tilSignupName);
        emailLayout = findViewById(R.id.tilSignupEmail);
        passwordLayout = findViewById(R.id.tilSignupPassword);
        confirmLayout = findViewById(R.id.tilSignupConfirm);
        nameInput = findViewById(R.id.etSignupName);
        emailInput = findViewById(R.id.etSignupEmail);
        passwordInput = findViewById(R.id.etSignupPassword);
        confirmInput = findViewById(R.id.etSignupConfirm);
        signupButton = findViewById(R.id.btnSignup);
        signupProgress = findViewById(R.id.signupProgress);

        clearErrorWhenTyping(nameInput, nameLayout);
        clearErrorWhenTyping(emailInput, emailLayout);
        clearErrorWhenTyping(passwordInput, passwordLayout);
        clearErrorWhenTyping(confirmInput, confirmLayout);
        passwordInput.addTextChangedListener(new SimpleTextWatcher() {
            @Override
            public void afterTextChanged(Editable editable) {
                confirmLayout.setError(null);
            }
        });

        signupButton.setOnClickListener(v -> submitRegistration());
        TextView loginLink = findViewById(R.id.tvLoginHere);
        loginLink.setOnClickListener(v -> navigateToLogin());
    }

    private void submitRegistration() {
        if (isSubmitting) {
            return;
        }

        clearAllErrors();

        String fullName = textOf(nameInput).trim();
        String email = textOf(emailInput).trim();
        String password = textOf(passwordInput);
        String confirmPassword = textOf(confirmInput);

        if (fullName.isEmpty()) {
            showValidationError(nameLayout, nameInput, R.string.signup_error_name_required);
            return;
        }
        if (fullName.length() < 2) {
            showValidationError(nameLayout, nameInput, R.string.signup_error_name_short);
            return;
        }
        if (email.isEmpty()) {
            showValidationError(emailLayout, emailInput, R.string.signup_error_email_required);
            return;
        }
        if (!android.util.Patterns.EMAIL_ADDRESS.matcher(email).matches()) {
            showValidationError(emailLayout, emailInput, R.string.signup_error_email_invalid);
            return;
        }
        if (password.isEmpty()) {
            showValidationError(passwordLayout, passwordInput, R.string.signup_error_password_required);
            return;
        }
        if (password.length() < 8) {
            showValidationError(passwordLayout, passwordInput, R.string.signup_error_password_short);
            return;
        }
        if (confirmPassword.isEmpty()) {
            showValidationError(confirmLayout, confirmInput, R.string.signup_error_confirm_required);
            return;
        }
        if (!password.equals(confirmPassword)) {
            showValidationError(confirmLayout, confirmInput, R.string.signup_error_password_mismatch);
            return;
        }

        setSubmitting(true);
        registerAccount(fullName, email, password, new RegistrationCallback() {
            @Override
            public void onSuccess() {
                runOnUiThread(() -> {
                    if (isFinishing() || isDestroyed()) {
                        return;
                    }
                    setSubmitting(false);
                    Toast.makeText(SignupActivity.this, R.string.signup_success, Toast.LENGTH_LONG).show();
                    navigateToLogin();
                });
            }

            @Override
            public void onError(String message) {
                runOnUiThread(() -> {
                    if (isFinishing() || isDestroyed()) {
                        return;
                    }
                    setSubmitting(false);
                    Snackbar.make(findViewById(R.id.main), message, Snackbar.LENGTH_LONG).show();
                });
            }
        });
    }

    private void registerAccount(String fullName, String email, String password,
                                RegistrationCallback callback) {
        // Replace this placeholder with the Firebase Auth or backend registration call.
        callback.onError(getString(R.string.signup_error_service_unavailable));
    }

    private void setSubmitting(boolean submitting) {
        isSubmitting = submitting;
        signupButton.setEnabled(!submitting);
        signupButton.setText(submitting ? R.string.signup_submitting : R.string.signup_create_account);
        signupProgress.setVisibility(submitting ? View.VISIBLE : View.GONE);
    }

    private void clearAllErrors() {
        nameLayout.setError(null);
        emailLayout.setError(null);
        passwordLayout.setError(null);
        confirmLayout.setError(null);
    }

    private void clearErrorWhenTyping(TextInputEditText input, TextInputLayout layout) {
        input.addTextChangedListener(new SimpleTextWatcher() {
            @Override
            public void afterTextChanged(Editable editable) {
                layout.setError(null);
            }
        });
    }

    private void showValidationError(TextInputLayout layout, TextInputEditText input, int messageId) {
        layout.setError(getString(messageId));
        input.requestFocus();
    }

    private String textOf(TextInputEditText input) {
        Editable editable = input.getText();
        return editable == null ? "" : editable.toString();
    }

    private void navigateToLogin() {
        android.content.Intent intent = new android.content.Intent(this, LoginActivity.class);
        intent.addFlags(android.content.Intent.FLAG_ACTIVITY_CLEAR_TOP
                | android.content.Intent.FLAG_ACTIVITY_SINGLE_TOP);
        startActivity(intent);
        finish();
    }

    private interface RegistrationCallback {
        void onSuccess();

        void onError(String message);
    }

    private abstract static class SimpleTextWatcher implements TextWatcher {
        @Override
        public void beforeTextChanged(CharSequence text, int start, int count, int after) {
        }

        @Override
        public void onTextChanged(CharSequence text, int start, int before, int count) {
        }
    }
}