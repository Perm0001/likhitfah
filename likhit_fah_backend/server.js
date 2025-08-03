// server.js (Node.js Backend Server)
const express = require('express');
const mysql = require('mysql2/promise'); // ใช้ mysql2/promise เพื่อรองรับ async/await
const bcrypt = require('bcryptjs'); // สำหรับแฮชรหัสผ่าน
const jwt = require('jsonwebtoken'); // สำหรับสร้าง JWT
const dotenv = require('dotenv'); // สำหรับโหลด environment variables
const cors = require('cors'); // สำหรับจัดการ CORS

// โหลด Environment Variables จากไฟล์ .env
dotenv.config();

const app = express();
const port = process.env.PORT || 3000; // พอร์ตสำหรับ Backend Server (Flutter จะเรียกมาที่นี่)

// Middleware
app.use(cors()); // อนุญาตให้ Flutter App เรียก API ได้
app.use(express.json()); // สำหรับ Parse JSON body จากคำขอ HTTP

// สร้าง Pool การเชื่อมต่อ MySQL เพื่อประสิทธิภาพที่ดีขึ้น
const pool = mysql.createPool({
    host: process.env.DB_HOST,
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    database: process.env.DB_DATABASE,
    waitForConnections: true,
    connectionLimit: 10,
    queueLimit: 0
});

// ตรวจสอบการเชื่อมต่อ Database เมื่อเริ่มต้น
pool.getConnection()
    .then(connection => {
        console.log('✅ Connected to MySQL database pool');
        connection.release(); // คืน Connection กลับ Pool
    })
    .catch(err => {
        console.error('❌ Error connecting to MySQL database:', err);
        console.error('🔥 Please ensure your MySQL server is running and credentials in .env are correct.');
        process.exit(1); // ออกจาก Process ถ้าเชื่อมต่อ DB ไม่ได้
    });

// ----------------------------------------------------
// API Endpoint สำหรับลงทะเบียนผู้ใช้ (Register)
// ----------------------------------------------------
app.post('/register', async (req, res) => {
    const { username, email, password } = req.body;

    // ตรวจสอบข้อมูลที่รับมา
    if (!username || !email || !password) {
        return res.status(400).json({ message: 'กรุณากรอกข้อมูลให้ครบถ้วน: ชื่อผู้ใช้, อีเมล, รหัสผ่าน' });
    }

    try {
        // ตรวจสอบว่าชื่อผู้ใช้หรืออีเมลถูกใช้ไปแล้วหรือยัง
        const [existingUsers] = await pool.query(
            'SELECT id FROM users WHERE username = ? OR email = ?',
            [username, email]
        );

        if (existingUsers.length > 0) {
            return res.status(409).json({ message: 'ชื่อผู้ใช้หรืออีเมลนี้ถูกใช้ไปแล้ว' });
        }

        // แฮชรหัสผ่าน
        const salt = await bcrypt.genSalt(10); // สร้าง Salt
        const passwordHash = await bcrypt.hash(password, salt); // แฮชรหัสผ่าน

        // บันทึกผู้ใช้ลงใน Database
        const [result] = await pool.query(
            'INSERT INTO users (username, email, password_hash) VALUES (?, ?, ?)',
            [username, email, passwordHash]
        );

        res.status(201).json({ message: '✅ ลงทะเบียนสำเร็จ! กรุณาเข้าสู่ระบบ' });

    } catch (error) {
        console.error('❌ Error during registration:', error);
        res.status(500).json({ message: 'เกิดข้อผิดพลาดภายในเซิร์ฟเวอร์ระหว่างลงทะเบียน', error: error.message });
    }
});

// ----------------------------------------------------
// API Endpoint สำหรับเข้าสู่ระบบผู้ใช้ (Login)
// ----------------------------------------------------
app.post('/login', async (req, res) => {
    // รับ username และ password จาก request body
    const { username, password } = req.body; 

    // ตรวจสอบข้อมูลที่รับมา
    if (!username || !password) {
        return res.status(400).json({ message: 'กรุณากรอกชื่อผู้ใช้และรหัสผ่าน' });
    }

    try {
        // ค้นหาผู้ใช้จากชื่อผู้ใช้ในฐานข้อมูล
        const [users] = await pool.query('SELECT * FROM users WHERE username = ?', [username]); 

        // ถ้าไม่พบผู้ใช้
        if (users.length === 0) {
            return res.status(401).json({ message: 'ชื่อผู้ใช้หรือรหัสผ่านไม่ถูกต้อง' }); 
        }

        const user = users[0];

        // ตรวจสอบรหัสผ่านที่แฮช
        const isMatch = await bcrypt.compare(password, user.password_hash);

        // ถ้าไม่ตรงกัน
        if (!isMatch) {
            return res.status(401).json({ message: 'ชื่อผู้ใช้หรือรหัสผ่านไม่ถูกต้อง' }); 
        }

        // สร้าง JWT (JSON Web Token) สำหรับผู้ใช้ที่เข้าสู่ระบบสำเร็จ
        const token = jwt.sign(
            { id: user.id, username: user.username, email: user.email },
            process.env.JWT_SECRET,
            { expiresIn: process.env.JWT_EXPIRES_IN }
        );

        res.status(200).json({
            success: true, // เพิ่ม success flag สำหรับ client
            message: '✅ เข้าสู่ระบบสำเร็จ!',
            token,
            user: {
                id: user.id,
                username: user.username,
                email: user.email
            }
        });

    } catch (error) {
        console.error('❌ Error during login:', error);
        res.status(500).json({ success: false, message: 'เกิดข้อผิดพลาดภายในเซิร์ฟเวอร์ระหว่างเข้าสู่ระบบ', error: error.message });
    }
});

// ----------------------------------------------------
// API Endpoint ทดสอบ (เป็นตัวอย่าง) - ต้องการ JWT ใน Header (Authorization: Bearer <token>)
// ----------------------------------------------------
app.get('/protected', (req, res) => {
    // Middleware สำหรับตรวจสอบ JWT
    const authHeader = req.headers['authorization'];
    const token = authHeader && authHeader.split(' ')[1]; // Expects "Bearer TOKEN"

    if (token == null) {
        return res.status(401).json({ message: 'Token ไม่ถูกต้อง หรือไม่มี Token' });
    }

    jwt.verify(token, process.env.JWT_SECRET, (err, user) => {
        if (err) {
            console.error('❌ JWT Verification Error:', err);
            return res.status(403).json({ message: 'Token ไม่ถูกต้องหรือไม่ได้รับอนุญาต' });
        }
        req.user = user; // เก็บข้อมูลผู้ใช้ที่ถอดรหัสจาก Token ไว้ใน req
        res.status(200).json({
            message: '✅ คุณเข้าถึงข้อมูล Protected ได้แล้ว!',
            user: req.user
        });
    });
});


// เริ่มต้น Server
app.listen(port, () => {
    console.log(`🚀 Node.js Backend Server กำลังทำงานที่ http://localhost:${port}`);
    console.log(`💡 API สำหรับลงทะเบียน: http://localhost:${port}/register (POST)`);
    console.log(`💡 API สำหรับเข้าสู่ระบบ: http://localhost:${port}/login (POST)`);
});
