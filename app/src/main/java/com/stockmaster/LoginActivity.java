package com.stockmaster;

import android.content.Intent;
import android.os.Bundle;
import android.text.Editable;
import android.text.TextWatcher;
import android.view.View;
import android.widget.ProgressBar;
import android.widget.TextView;

import androidx.activity.EdgeToEdge;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsControllerCompat;
import androidx.core.view.WindowInsetsCompat;

import com.google.android.material.button.MaterialButton;
import com.google.android.material.snackbar.Snackbar;
import com.google.android.material.textfield.TextInputEditText;
import com.google.android.material.textfield.TextInputLayout;

public class LoginActivity extends AppCompatActivity {

    private TextInputLayout emailLayout;
    private TextInputLayout passwordLayout;
    private TextInputEditText emailInput;
    private TextInputEditText passwordInput;
    private MaterialButton loginButton;
    private ProgressBar loginProgress;
    private boolean isSubmitting;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        androidx.core.splashscreen.SplashScreen.installSplashScreen(this);
        super.onCreate(savedInstanceState);
        EdgeToEdge.enable(this);
        WindowInsetsControllerCompat insetsController =
                new WindowInsetsControllerCompat(getWindow(), getWindow().getDecorView());
        insetsController.setAppearanceLightStatusBars(false);
        insetsController.setAppearanceLightNavigationBars(false);
        setContentView(R.layout.login);

        View root = findViewById(R.id.main);
        ViewCompat.setOnApplyWindowInsetsListener(root, (v, insets) -> {
            Insets systemBars = insets.getInsets(WindowInsetsCompat.Type.systemBars());
            v.setPadding(systemBars.left, systemBars.top, systemBars.right, systemBars.bottom);
            return insets;
        });

        emailLayout = findViewById(R.id.tilLoginEmail);
        passwordLayout = findViewById(R.id.tilLoginPassword);
        emailInput = findViewById(R.id.etLoginEmail);
        passwordInput = findViewById(R.id.etLoginPassword);
        loginButton = findViewById(R.id.btnLogin);
        loginProgress = findViewById(R.id.loginProgress);

        clearErrorWhenTyping(emailInput, emailLayout);
        clearErrorWhenTyping(passwordInput, passwordLayout);
        loginButton.setOnClickListener(v -> submitLogin());

        TextView forgotPasswordLink = findViewById(R.id.tvForgotPassword);
        forgotPasswordLink.setOnClickListener(v ->
                startActivity(new Intent(LoginActivity.this, forgetpassword.class)));

        TextView createAccountLink = findViewById(R.id.tvCreateNewOne);
        createAccountLink.setOnClickListener(v ->
                startActivity(new Intent(LoginActivity.this, SignupActivity.class)));
    }

    private void submitLogin() {
        if (isSubmitting) {
            return;
        }

        clearAllErrors();

        String email = textOf(emailInput).trim();
        String password = textOf(passwordInput);

        if (email.isEmpty()) {
            showValidationError(emailLayout, emailInput, R.string.login_error_email_required);
            return;
        }
        if (!android.util.Patterns.EMAIL_ADDRESS.matcher(email).matches()) {
            showValidationError(emailLayout, emailInput, R.string.login_error_email_invalid);
            return;
        }
        if (password.isEmpty()) {
            showValidationError(passwordLayout, passwordInput, R.string.login_error_password_required);
            return;
        }

        setSubmitting(true);
        authenticate(email, password, new AuthenticationCallback() {
            @Override
            public void onSuccess() {
                runOnUiThread(() -> {
                    if (isFinishing() || isDestroyed()) {
                        return;
                    }
                    setSubmitting(false);
                    startActivity(new Intent(LoginActivity.this, mainscreen.class));
                    finish();
                });
            }

            @Override
            public void onError(String message) {
                runOnUiThread(() -> {
                    if (isFinishing() || isDestroyed()) {
                        return;
                    }
                    setSubmitting(false);
                    Snackbar snackbar = Snackbar.make(
                            findViewById(R.id.main), message, Snackbar.LENGTH_LONG);
                    snackbar.setBackgroundTint(getColor(R.color.signup_surface));
                    snackbar.setTextColor(getColor(R.color.signup_text));
                    snackbar.show();
                });
            }
        });
    }

    private void authenticate(String email, String password, AuthenticationCallback callback) {
        // Replace this placeholder with the Firebase Auth or backend login call.
        callback.onError(getString(R.string.login_error_service_unavailable));
    }

    private void setSubmitting(boolean submitting) {
        isSubmitting = submitting;
        loginButton.setEnabled(!submitting);
        loginButton.setText(submitting ? R.string.login_submitting : R.string.login_button);
        loginProgress.setVisibility(submitting ? View.VISIBLE : View.GONE);
    }

    private void clearErrorWhenTyping(TextInputEditText input, TextInputLayout layout) {
        input.addTextChangedListener(new SimpleTextWatcher() {
            @Override
            public void afterTextChanged(Editable editable) {
                layout.setError(null);
            }
        });
    }

    private void clearAllErrors() {
        emailLayout.setError(null);
        passwordLayout.setError(null);
    }

    private void showValidationError(TextInputLayout layout, TextInputEditText input, int messageId) {
        layout.setError(getString(messageId));
        input.requestFocus();
    }

    private String textOf(TextInputEditText input) {
        Editable editable = input.getText();
        return editable == null ? "" : editable.toString();
    }

    private interface AuthenticationCallback {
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
