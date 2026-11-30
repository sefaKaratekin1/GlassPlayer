const express = require('express');
const cors = require('cors');
const fs = require('fs');
const path = require('path');

const app = express();
const PORT = process.env.PORT || 3000;
const DATA_FILE = path.join(__dirname, 'database.json');

// Admin anahtarı: İster Render ortam değişkeninden (ADMIN_SECRET), ister varsayılandan alınır
const EXPECTED_SECRET = process.env.ADMIN_SECRET || 'GP_ADMIN_MASTER_2026';

app.use(cors());
app.use(express.json({ limit: '50mb' }));

let db = {
  users: [],
  groups: [],
  messages: []
};

if (fs.existsSync(DATA_FILE)) {
  try {
    const raw = fs.readFileSync(DATA_FILE, 'utf8');
    db = JSON.parse(raw);
  } catch (err) {
    console.error('Veritabanı okunamadı:', err);
  }
}

function saveDB() {
  fs.writeFileSync(DATA_FILE, JSON.stringify(db, null, 2));
}

// ---------------- API ENDPOINTS ---------------- //

app.get('/api/health', (req, res) => {
  res.json({ status: 'ok', server: 'GlassPlayer Cloud', time: new Date() });
});

// 1. Kullanıcı Kaydı / Girişi
app.post('/api/auth/register', (req, res) => {
  const { username, displayName, bio } = req.body;
  if (!username) {
    return res.status(400).json({ error: 'Kullanıcı adı gerekli' });
  }

  const cleanUsername = username.trim().toLowerCase();
  let user = db.users.find(u => u.username === cleanUsername);

  if (user) {
    return res.json({ message: 'Giriş yapıldı', user });
  }

  user = {
    id: 'user_' + Date.now() + '_' + Math.random().toString(36).substr(2, 6),
    username: cleanUsername,
    displayName: displayName || cleanUsername,
    role: 'Dinleyici',
    bio: bio || '',
    followingUserIds: [],
    followerCount: 0,
    isVerifiedArtist: false,
    createdAt: new Date()
  };

  db.users.push(user);
  saveDB();
  res.json({ message: 'Kayıt başarılı', user });
});

// 2. Kullanıcıları Listele
app.get('/api/users', (req, res) => {
  res.json({ users: db.users });
});

// 3. Takip Et / Takipten Çık
app.post('/api/users/follow', (req, res) => {
  const { currentUserId, targetUserId } = req.body;
  const user = db.users.find(u => u.id === currentUserId);
  const target = db.users.find(u => u.id === targetUserId);

  if (!user || !target) {
    return res.status(404).json({ error: 'Kullanıcı bulunamadı' });
  }

  const index = user.followingUserIds.indexOf(targetUserId);
  if (index >= 0) {
    user.followingUserIds.splice(index, 1);
    target.followerCount = Math.max(0, target.followerCount - 1);
  } else {
    user.followingUserIds.push(targetUserId);
    target.followerCount += 1;
  }

  saveDB();
  res.json({ success: true, following: user.followingUserIds.includes(targetUserId), targetFollowers: target.followerCount });
});

// 4. Sohbet Grupları
app.get('/api/groups', (req, res) => {
  res.json({ groups: db.groups });
});

app.post('/api/groups', (req, res) => {
  const { name, description, creatorId } = req.body;
  if (!name) return res.status(400).json({ error: 'Grup adı gerekli' });

  const group = {
    id: 'grp_' + Date.now() + '_' + Math.random().toString(36).substr(2, 6),
    name: name.trim(),
    description: description || '',
    createdBy: creatorId,
    memberIds: [creatorId],
    createdAt: new Date()
  };

  db.groups.push(group);
  saveDB();
  res.json({ group });
});

// 5. Mesajlar
app.get('/api/messages', (req, res) => {
  const { groupId, userA, userB } = req.query;
  
  if (groupId) {
    const list = db.messages.filter(m => m.groupId === groupId);
    return res.json({ messages: list });
  }

  if (userA && userB) {
    const list = db.messages.filter(m => 
      (m.senderId === userA && m.recipientId === userB) ||
      (m.senderId === userB && m.recipientId === userA)
    );
    return res.json({ messages: list });
  }

  res.json({ messages: db.messages });
});

app.post('/api/messages', (req, res) => {
  const { senderId, senderName, text, imageBase64, gifUrl, groupId, recipientId } = req.body;
  
  if (!text && !imageBase64 && !gifUrl) {
    return res.status(400).json({ error: 'Mesaj içeriği boş olamaz' });
  }

  const message = {
    id: 'msg_' + Date.now() + '_' + Math.random().toString(36).substr(2, 6),
    senderId,
    senderName,
    text: text || '',
    imageBase64: imageBase64 || null,
    gifUrl: gifUrl || null,
    groupId: groupId || null,
    recipientId: recipientId || null,
    timestamp: new Date()
  };

  db.messages.push(message);
  saveDB();
  res.json({ message });
});

// 6. Admin Doğrulama ve Şarkıcı Yapma
app.post('/api/admin/promote', (req, res) => {
  const { secretKey, targetUserId, action } = req.body;

  if (secretKey !== EXPECTED_SECRET) {
    return res.status(403).json({ error: 'Geçersiz admin anahtarı!' });
  }

  const target = db.users.find(u => u.id === targetUserId);
  if (!target) {
    return res.status(404).json({ error: 'Kullanıcı bulunamadı' });
  }

  if (action === 'demote') {
    target.role = 'Dinleyici';
    target.isVerifiedArtist = false;
  } else {
    target.role = 'Sanatçı / Şarkıcı';
    target.isVerifiedArtist = true;
  }

  saveDB();
  res.json({ success: true, user: target });
});

app.listen(PORT, () => {
  console.log(`GlassPlayer sunucusu ${PORT} portunda çalışıyor.`);
});
