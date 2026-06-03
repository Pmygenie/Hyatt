/**
 * LoginPage — CR-0030 (updated per owner feedback).
 *
 * Responsive login screen matching the MyGenie brand.
 * - All corners: rounded-md (match Reset button)
 * - Colors: orange rgb(242,107,51), green rgb(50,153,55)
 * - White bg, black-bordered fields, black icons
 * - No italic tagline, bold, project system font
 * - New brand logo (brand_logo.png)
 * - Smaller card (max-w-[380px])
 */
import { useState } from "react";
import { useNavigate } from "react-router-dom";
import { Eye, EyeOff, User, Lock } from "lucide-react";
import useAuthStore from "@/store/useAuthStore";
import { loginApi } from "@/api/auth";

export default function LoginPage() {
  const navigate = useNavigate();
  const setAuth = useAuthStore((s) => s.setAuth);

  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [showPassword, setShowPassword] = useState(false);
  const [remember, setRemember] = useState(false);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState("");

  async function handleSubmit(e) {
    e.preventDefault();
    setError("");
    if (!email.trim() || !password.trim()) {
      setError("Please enter both email and password.");
      return;
    }
    setLoading(true);
    try {
      const data = await loginApi(email, password);
      const token =
        data?.data?.token ||
        data?.token ||
        data?.access_token ||
        data?.data?.access_token ||
        null;
      const user = data?.data?.user || data?.user || { email };
      if (!token) {
        setError("Login failed — no token received.");
        return;
      }
      setAuth(token, user, remember);
      navigate("/", { replace: true });
    } catch (err) {
      const detail =
        err?.response?.data?.detail?.errors?.[0]?.message ||
        err?.response?.data?.detail?.message ||
        err?.response?.data?.detail?.detail ||
        (typeof err?.response?.data?.detail === "string"
          ? err.response.data.detail
          : null) ||
        err?.response?.data?.message ||
        "Invalid email or password.";
      setError(typeof detail === "string" ? detail : "Invalid email or password.");
    } finally {
      setLoading(false);
    }
  }

  return (
    <div
      data-testid="login-page"
      className="min-h-screen flex items-center justify-center px-4"
      style={{ backgroundColor: "#FFFFFF" }}
    >
      {/* Hide browser native password reveal icons */}
      <style>{`
        input::-ms-reveal,
        input::-ms-clear,
        input::-webkit-credentials-auto-fill-button,
        input[type="password"]::-webkit-textfield-decoration-container > button {
          display: none !important;
          -webkit-appearance: none !important;
        }
      `}</style>

      <form
        data-testid="login-form"
        onSubmit={handleSubmit}
        className="w-full max-w-[380px] rounded-md shadow-xl px-6 py-8 sm:px-8 sm:py-10 flex flex-col items-center gap-5"
        style={{ backgroundColor: "#FFFFFF", border: "1px solid #E5E7EB" }}
      >
        {/* Logo */}
        <img
          data-testid="login-logo"
          src="/brand_logo.png"
          alt="MyGenie logo"
          className="w-40 h-auto sm:w-48 object-contain"
        />

        {/* Tagline */}
        <div className="text-center space-y-0.5">
          <p
            data-testid="login-tagline-line1"
            className="text-base sm:text-lg font-bold"
            style={{ color: "rgb(242, 107, 51)" }}
          >
            Streamlined Hospitality.
          </p>
          <p
            data-testid="login-tagline-line2"
            className="text-base sm:text-lg font-bold"
            style={{ color: "rgb(50, 153, 55)" }}
          >
            Exceptional Experience.
          </p>
        </div>

        {/* Error */}
        {error && (
          <div
            data-testid="login-error"
            className="w-full text-center text-sm py-2 px-3 rounded-md"
            style={{ backgroundColor: "#FEE2E2", color: "#DC2626" }}
          >
            {error}
          </div>
        )}

        {/* Email */}
        <div className="w-full relative">
          <User
            size={18}
            className="absolute left-3.5 top-1/2 -translate-y-1/2"
            style={{ color: "#000000" }}
          />
          <input
            data-testid="login-email-input"
            type="email"
            placeholder="Email"
            value={email}
            onChange={(e) => setEmail(e.target.value)}
            autoComplete="email"
            className="w-full pl-11 pr-4 py-2.5 rounded-md border text-sm outline-none transition-colors focus:ring-1 focus:ring-gray-400"
            style={{
              borderColor: "#000000",
              backgroundColor: "#FFFFFF",
              color: "#1F2937",
            }}
          />
        </div>

        {/* Password */}
        <div className="w-full relative">
          <Lock
            size={18}
            className="absolute left-3.5 top-1/2 -translate-y-1/2"
            style={{ color: "#000000" }}
          />
          <input
            data-testid="login-password-input"
            type={showPassword ? "text" : "password"}
            placeholder="Password"
            value={password}
            onChange={(e) => setPassword(e.target.value)}
            autoComplete="current-password"
            className="w-full pl-11 pr-11 py-2.5 rounded-md border text-sm outline-none transition-colors focus:ring-1 focus:ring-gray-400"
            style={{
              borderColor: "#000000",
              backgroundColor: "#FFFFFF",
              color: "#1F2937",
              WebkitTextSecurity: showPassword ? "none" : undefined,
            }}
          />
          <button
            data-testid="login-toggle-password"
            type="button"
            onClick={() => setShowPassword((v) => !v)}
            className="absolute right-3.5 top-1/2 -translate-y-1/2"
            tabIndex={-1}
          >
            {showPassword ? (
              <EyeOff size={18} style={{ color: "#000000" }} />
            ) : (
              <Eye size={18} style={{ color: "#000000" }} />
            )}
          </button>
        </div>

        {/* Remember me */}
        <label
          data-testid="login-remember-label"
          className="w-full flex items-center gap-2 cursor-pointer select-none"
        >
          <input
            data-testid="login-remember-checkbox"
            type="checkbox"
            checked={remember}
            onChange={(e) => setRemember(e.target.checked)}
            className="w-4 h-4 rounded border-gray-300"
            style={{ accentColor: "rgb(50, 153, 55)" }}
          />
          <span className="text-sm" style={{ color: "#374151" }}>
            Remember me
          </span>
        </label>

        {/* Submit */}
        <button
          data-testid="login-submit-button"
          type="submit"
          disabled={loading}
          className="w-full py-2.5 rounded-md text-white font-bold text-sm sm:text-base uppercase tracking-wider transition-opacity disabled:opacity-60"
          style={{ backgroundColor: "rgb(50, 153, 55)" }}
        >
          {loading ? "Logging in..." : "LOG IN"}
        </button>
      </form>
    </div>
  );
}
