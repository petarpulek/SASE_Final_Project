const db = require('../config/db');

// Get all reminders for the logged-in user
exports.getTasks = async (req, res) => {
  try {
    const [reminders] = await db.execute(
      'SELECT * FROM reminders WHERE user_id = ?',
      [req.user.id]
    );
    res.json(reminders);
  } catch (err) {
    console.error('Error fetching reminders:', err);
    res.status(500).json({ error: 'Failed to fetch reminders' });
  }
};

// Create a new reminder
exports.createTask = async (req, res) => {
  const { title, description } = req.body;

  if (!title) {
    return res.status(400).json({ error: 'Title is required' });
  }

  try {
    await db.execute(
      'INSERT INTO reminders (title, description, user_id) VALUES (?, ?, ?)',
      [title, description || '', req.user.id]
    );
    res.status(201).json({ message: 'Reminder created successfully' });
  } catch (err) {
    console.error('Error creating reminder:', err);
    res.status(500).json({ error: 'Failed to create reminder' });
  }
};

// Update an existing reminder
exports.updateTask = async (req, res) => {
  const reminderId = req.params.id;
  const { title, description } = req.body;

  try {
    const [existing] = await db.execute(
      'SELECT * FROM reminders WHERE id = ? AND user_id = ?',
      [reminderId, req.user.id]
    );

    if (existing.length === 0) {
      return res.status(404).json({ error: 'Reminder not found or unauthorized' });
    }

    await db.execute(
      'UPDATE reminders SET title = ?, description = ? WHERE id = ?',
      [
        title || existing[0].title,
        description || existing[0].description,
        reminderId,
      ]
    );

    res.json({ message: 'Reminder updated successfully' });
  } catch (err) {
    console.error('Error updating reminder:', err);
    res.status(500).json({ error: 'Failed to update reminder' });
  }
  
};

exports.deleteTask = async (req, res) => {
  const reminderId = req.params.id;

  try {
    const [result] = await db.execute(
      'DELETE FROM reminders WHERE id = ? AND user_id = ?',
      [reminderId, req.user.id]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({ error: 'Reminder not found or unauthorized' });
    }

    res.json({ message: 'Reminder deleted successfully' });
  } catch (err) {
    console.error('Error deleting reminder:', err);
    res.status(500).json({ error: 'Failed to delete reminder' });
  }
};