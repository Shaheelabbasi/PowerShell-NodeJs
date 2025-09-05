import express from "express";
import multer from "multer";
import path from "path";
import { fileURLToPath } from "url";
import fs from "fs";

const app = express();
const port = 3000;

// Setup __dirname in ES modules
const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

console.log("filename is", __filename, "dir");

// Create uploads directory if not exists
const uploadDir = path.join(__dirname, "uploads");
if (!fs.existsSync(uploadDir)) {
  fs.mkdirSync(uploadDir);
}

// Configure Multer to store uploads in ./uploads folder
const storage = multer.diskStorage({
  destination: (req, file, cb) => {
    cb(null, uploadDir);
  },
  filename: (req, file, cb) => {
    cb(null, file.originalname); // Save with original filename
  },
});

const upload = multer({ storage });

// Test route
app.get("/", (req, res) => {
  res.send("✅ API is running. POST your screenshot to /api/upload");
});

// Upload route
app.post("/api/upload", upload.single("file"), (req, res) => {
  console.log("📸 Screenshot received:", req.file.filename);

  const fileUrl = `http://localhost:${port}/uploads/${req.file.filename}`;
  res.json({ message: "Upload successful", fileUrl });
});

// Serve uploaded files statically
app.use("/uploads", express.static(uploadDir));

// Start server
app.listen(port, "0.0.0.0", () => {
  console.log(`🚀 Server running at http://localhost:${port}`);
});
