import React, { useEffect, useState } from "react";
import api from "../api/axios"; 
import { useNavigate } from "react-router-dom";
import "../App.css";            


const Dashboard = ({ clearInterval }) => {
  const [reminders, setTasks] = useState([]);
  const [title, setTitle] = useState("");
  const [desc, setDesc] = useState("");
  const navigate = useNavigate();

  useEffect(() => {
    fetchTasks();

  }, []);

  const fetchTasks = async () => {
    try {
      const res = await api.get("/reminders");
      setTasks(res.data);
    } catch (err) {
      if (err.response && err.response.status === 401) {
        handleLogout();
      }
    }
  };

  const handleAdd = async (e) => {
    e.preventDefault();
    await api.post("/reminders", { title, description: desc });
    setTitle("");
    setDesc("");
    fetchTasks();
  };

  const handleDelete = async (id) => {
    await api.delete(`/reminders/${id}`);
    fetchTasks();
  };


 const handleLogout = () => {
  localStorage.removeItem("accessToken");
  localStorage.removeItem("refreshToken");
  navigate("/login");
  window.location.reload();
};


  return (
    <div className="dashboard-layout">
      <div className="dashboard-sidebar">
        <button className="logout-btn" onClick={handleLogout}>Logout</button>
        <h2>Reminder Dashboard</h2>
        <form className="add-reminder-form" onSubmit={handleAdd}>
          <input
            type="text"
            placeholder="Reminder Title"
            value={title}
            onChange={e => setTitle(e.target.value)}
            required
          />
          <input
            type="text"
            placeholder="Description"
            value={desc}
            onChange={e => setDesc(e.target.value)}
          />
          <button type="submit">Add Reminder</button>
        </form>
      </div>
      <div className="dashboard-main">
        <div className="reminders-header">
          <span>Your Reminders</span>
        </div>
        <div className="reminder-list-wide">
          {reminders.length === 0 ? (
            <div className="no-reminders-msg">No reminders yet. Add your first reminder!</div>
          ) : (
            reminders.map(t => (
              <div key={t.id} className="reminder-row-wide">
                <div>
                  <strong className="reminder-title">{t.title}</strong>
                  {t.description ? <span className="reminder-desc"> — {t.description}</span> : ""}
                </div>
                <button className="reminder-delete-btn" onClick={() => handleDelete(t.id)}>Delete</button>
              </div>
            ))
          )}
        </div>
      </div>
    </div>
  );
};

export default Dashboard;
