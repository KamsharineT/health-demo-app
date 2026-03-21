import { useState } from "react";
import { login } from "../api";

export default function LoginForm({ onLoginSuccess }) {
  const [username, setUsername] = useState("");
  const [password, setPassword] = useState("");
  const [error, setError] = useState("");

  const submit = async (e) => {
    e.preventDefault();
    setError("");

    try {
      await login({ username, password });
      onLoginSuccess();
    } catch (err) {
      console.error("Login failed", err);
      setError("Login failed: check username/password");
    }
  };

  return (
    <div style={{ maxWidth: "400px", margin: "20px auto", padding: "10px", border: "1px solid #ccc", borderRadius: "8px" }}>
      <h2>Login</h2>
      <form onSubmit={submit} style={{ display: "flex", flexDirection: "column", gap: "8px" }}>
        <input
          value={username}
          type="text"
          placeholder="Username"
          onChange={(e) => setUsername(e.target.value)}
          required
          style={{ padding: "8px" }}
        />
        <input
          value={password}
          type="password"
          placeholder="Password"
          onChange={(e) => setPassword(e.target.value)}
          required
          style={{ padding: "8px" }}
        />
        <button type="submit" style={{ padding: "8px", backgroundColor: "#1890ff", color: "#fff", border: "none", borderRadius: "4px" }}>
          Login
        </button>
      </form>
      {error && <p style={{ color: "#e60000" }}>{error}</p>}
    </div>
  );
}
