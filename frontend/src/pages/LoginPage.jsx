/**
 * LoginPage — CR-0030.
 *
 * Responsive login screen matching the MyGenie brand reference image.
 * - Desktop: centred 440px card
 * - Tablet: centred 440px card
 * - Mobile (<640px): card with 16px gutter (calc(100% - 2rem))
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
      style={{ backgroundColor: "#F0F2F5" }}
    >
      <form
        data-testid="login-form"
        onSubmit={handleSubmit}
        className="w-full max-w-[440px] rounded-2xl shadow-xl px-8 py-10 sm:px-10 sm:py-12 flex flex-col items-center gap-6"
        style={{ backgroundColor: "#FFFFFF" }}
      >
        {/* Logo */}
        <img
          data-testid="login-logo"
          src="/mygenie-logo.png"
          alt="MyGenie logo"
          className="w-20 h-20 sm:w-24 sm:h-24 object-contain"
        />

        {/* Tagline */}
        <div className="text-center space-y-1">
          <p
            data-testid="login-tagline-line1"
            className="text-lg sm:text-xl font-semibold italic"
            style={{ color: "#F97316" }}
          >
            Streamlined Hospitality.
          </p>
          <p
            data-testid="login-tagline-line2"
            className="text-lg sm:text-xl font-semibold italic"
            style={{ color: "#22C55E" }}
          >
            Exceptional Experience.
          </p>
        </div>

        {/* Error */}
        {error && (
          <div
            data-testid="login-error"
            className="w-full text-center text-sm py-2 px-3 rounded-lg"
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
            style={{ color: "#9CA3AF" }}
          />
          <input
            data-testid="login-email-input"
            type="email"
            placeholder="Email"
            value={email}
            onChange={(e) => setEmail(e.target.value)}
            autoComplete="email"
            className="w-full pl-11 pr-4 py-3 rounded-xl border text-sm sm:text-base outline-none transition-colors focus:border-green-500"
            style={{
              borderColor: "#E5E7EB",
              backgroundColor: "#F9FAFB",
              color: "#1F2937",
            }}
          />
        </div>

        {/* Password */}
        <div className="w-full relative">
          <Lock
            size={18}
            className="absolute left-3.5 top-1/2 -translate-y-1/2"
            style={{ color: "#9CA3AF" }}
          />
          <input
            data-testid="login-password-input"
            type={showPassword ? "text" : "password"}
            placeholder="Password"
            value={password}
            onChange={(e) => setPassword(e.target.value)}
            autoComplete="current-password"
            className="w-full pl-11 pr-11 py-3 rounded-xl border text-sm sm:text-base outline-none transition-colors focus:border-green-500"
            style={{
              borderColor: "#E5E7EB",
              backgroundColor: "#F9FAFB",
              color: "#1F2937",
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
              <EyeOff size={18} style={{ color: "#9CA3AF" }} />
            ) : (
              <Eye size={18} style={{ color: "#9CA3AF" }} />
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
            className="w-4 h-4 rounded border-gray-300 accent-green-600"
          />
          <span className="text-sm" style={{ color: "#6B7280" }}>
            Remember me
          </span>
        </label>

        {/* Submit */}
        <button
          data-testid="login-submit-button"
          type="submit"
          disabled={loading}
          className="w-full py-3.5 rounded-full text-white font-bold text-base sm:text-lg uppercase tracking-wider transition-opacity disabled:opacity-60"
          style={{ backgroundColor: "#22C55E" }}
        >
          {loading ? "Logging in..." : "LOG IN"}
        </button>
      </form>
    </div>
  );
}
