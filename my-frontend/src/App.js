// src/App.js
import { useState, useEffect } from "react";
import HealthCheck from "./components/HealthCheck";
import ItemList from "./components/ItemList";
import AddItemForm from "./components/AddItemForm";
import LoginForm from "./components/LoginForm";
import { clearTokens, AUTH_LOGOUT_EVENT } from "./api";

function App() {
  const [refresh, setRefresh] = useState(false);
  const [isAuthenticated, setIsAuthenticated] = useState(false);

  useEffect(() => {
    const token = localStorage.getItem("access_token");
    setIsAuthenticated(Boolean(token));
  }, []);

  useEffect(() => {
    const handleForcedLogout = () => setIsAuthenticated(false);
    window.addEventListener(AUTH_LOGOUT_EVENT, handleForcedLogout);
    return () => window.removeEventListener(AUTH_LOGOUT_EVENT, handleForcedLogout);
  }, []);

  const onLoginSuccess = () => setIsAuthenticated(true);

  const handleLogout = () => {
    clearTokens();
    setIsAuthenticated(false);
  };

  if (!isAuthenticated) {
    return <LoginForm onLoginSuccess={onLoginSuccess} />;
  }

  return (
    <div style={{ maxWidth: "600px", margin: "20px auto", fontFamily: "Arial, sans-serif" }}>
      <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center" }}>
        <h1>Demo - Synapxe</h1>
        <button onClick={handleLogout} style={{ padding: "6px 12px", background: "#ff4d4f", color: "#fff", border: "none", borderRadius: "4px" }}>
          Logout
        </button>
      </div>
      <HealthCheck />
      <AddItemForm refreshItems={() => setRefresh(!refresh)} />
      <ItemList refreshKey={refresh} />
    </div>
  );
}

export default App;