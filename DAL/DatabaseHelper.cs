// File: DAL/DatabaseHelper.cs
// C# 5 compatible — no => syntax, no $ strings

using System;
using System.Data;
using System.Data.SqlClient;
using System.Configuration;
using System.Collections.Generic;

namespace DigitalSignatureSystem.DAL
{
    public class DatabaseHelper
    {
        private readonly string _connStr;

        public DatabaseHelper()
        {
            _connStr = ConfigurationManager.ConnectionStrings["DigitalSignatureDB"].ConnectionString;
        }

        private SqlConnection GetConnection()
        {
            return new SqlConnection(_connStr);
        }

        // ── Save PDF Document ────────────────────────────────────
        public int SaveDocument(string pdfName, string filePath, int totalPages)
        {
            using (var conn = GetConnection())
            {
                conn.Open();
                using (var cmd = new SqlCommand("sp_SaveDocument", conn))
                {
                    cmd.CommandType = CommandType.StoredProcedure;
                    cmd.Parameters.AddWithValue("@PDFName", pdfName);
                    cmd.Parameters.AddWithValue("@FilePath", filePath);
                    cmd.Parameters.AddWithValue("@TotalPages", totalPages);
                    var p = new SqlParameter("@DocumentID", SqlDbType.Int);
                    p.Direction = ParameterDirection.Output;
                    cmd.Parameters.Add(p);
                    cmd.ExecuteNonQuery();
                    return (int)p.Value;
                }
            }
        }

        // ── Save Signature (pixel coords + canvasSize + isCopy) ──
        public SignatureResult SaveSignature(
            int documentId, string pdfName, int pageNumber,
            string vendorName, int xPx, int yPx,
            int canvasWidth, int canvasHeight, bool isCopy)
        {
            using (var conn = GetConnection())
            {
                conn.Open();
                using (var cmd = new SqlCommand("sp_SaveSignature", conn))
                {
                    cmd.CommandType = CommandType.StoredProcedure;
                    cmd.Parameters.AddWithValue("@DocumentID", documentId);
                    cmd.Parameters.AddWithValue("@PDFName", pdfName);
                    cmd.Parameters.AddWithValue("@PageNumber", pageNumber);
                    cmd.Parameters.AddWithValue("@VendorName", vendorName);
                    cmd.Parameters.AddWithValue("@XPosition", (decimal)xPx);   // pixels stored as decimal column
                    cmd.Parameters.AddWithValue("@YPosition", (decimal)yPx);
                    cmd.Parameters.AddWithValue("@SignatureMode", "dynamic");
                    cmd.Parameters.AddWithValue("@CanvasWidth", canvasWidth);
                    cmd.Parameters.AddWithValue("@CanvasHeight", canvasHeight);
                    cmd.Parameters.AddWithValue("@IsCopy", isCopy);

                    var pSigId = new SqlParameter("@SignatureID", SqlDbType.Int); pSigId.Direction = ParameterDirection.Output;
                    var pCount = new SqlParameter("@SignatureCount", SqlDbType.Int); pCount.Direction = ParameterDirection.Output;
                    var pDisable = new SqlParameter("@IsDisabled", SqlDbType.Bit); pDisable.Direction = ParameterDirection.Output;

                    cmd.Parameters.Add(pSigId);
                    cmd.Parameters.Add(pCount);
                    cmd.Parameters.Add(pDisable);
                    cmd.ExecuteNonQuery();

                    var res = new SignatureResult();
                    res.SignatureID = (int)pSigId.Value;
                    res.SignatureCount = (int)pCount.Value;
                    res.IsDisabled = (bool)pDisable.Value;
                    return res;
                }
            }
        }

        // ── Get All Signatures ───────────────────────────────────
        public List<SignatureRecord> GetSignatures(int documentId)
        {
            var list = new List<SignatureRecord>();
            using (var conn = GetConnection())
            {
                conn.Open();
                using (var cmd = new SqlCommand("sp_GetSignatures", conn))
                {
                    cmd.CommandType = CommandType.StoredProcedure;
                    cmd.Parameters.AddWithValue("@DocumentID", documentId);
                    using (var r = cmd.ExecuteReader())
                    {
                        while (r.Read())
                        {
                            var rec = new SignatureRecord();
                            rec.SignatureID = r.GetInt32(0);
                            rec.PDFName = r.GetString(1);
                            rec.PageNumber = r.GetInt32(2);
                            rec.VendorName = r.GetString(3);
                            rec.XPosition = r.GetDecimal(4);   // pixels
                            rec.YPosition = r.GetDecimal(5);   // pixels
                            rec.SignedOn = r.GetDateTime(6);
                            rec.IsConfirmed = r.GetBoolean(7);
                            rec.SignatureCount = r.GetInt32(8);
                            rec.IsDisabled = r.GetBoolean(9);
                            rec.SignatureMode = r.IsDBNull(10) ? "dynamic" : r.GetString(10);
                            rec.CanvasWidth = r.GetInt32(11);
                            rec.CanvasHeight = r.GetInt32(12);
                            rec.IsCopy = r.GetBoolean(13);
                            list.Add(rec);
                        }
                    }
                }
            }
            return list;
        }

        // ── Page Status ──────────────────────────────────────────
        public PageStatusRecord GetPageStatus(int documentId, int pageNumber)
        {
            using (var conn = GetConnection())
            {
                conn.Open();
                using (var cmd = new SqlCommand("sp_GetPageStatus", conn))
                {
                    cmd.CommandType = CommandType.StoredProcedure;
                    cmd.Parameters.AddWithValue("@DocumentID", documentId);
                    cmd.Parameters.AddWithValue("@PageNumber", pageNumber);
                    using (var r = cmd.ExecuteReader())
                    {
                        if (r.Read())
                        {
                            var rec = new PageStatusRecord();
                            rec.SignatureCount = r.GetInt32(0);
                            rec.IsDisabled = r.GetBoolean(1);
                            rec.IsConfirmed = r.GetBoolean(2);
                            return rec;
                        }
                    }
                }
            }
            return new PageStatusRecord();
        }

        // ── Confirm All ──────────────────────────────────────────
        public void ConfirmSignatures(int documentId)
        {
            using (var conn = GetConnection())
            {
                conn.Open();
                using (var cmd = new SqlCommand("sp_ConfirmSignatures", conn))
                {
                    cmd.CommandType = CommandType.StoredProcedure;
                    cmd.Parameters.AddWithValue("@DocumentID", documentId);
                    cmd.ExecuteNonQuery();
                }
            }
        }

        // ── Delete Signature ─────────────────────────────────────
        public void DeleteSignature(int signatureId, int documentId, int pageNumber)
        {
            using (var conn = GetConnection())
            {
                conn.Open();
                using (var tran = conn.BeginTransaction())
                {
                    try
                    {
                        using (var cmd = new SqlCommand(
                            "DELETE FROM SignatureDetails WHERE SignatureID=@SigID AND IsConfirmed=0",
                            conn, tran))
                        {
                            cmd.Parameters.AddWithValue("@SigID", signatureId);
                            cmd.ExecuteNonQuery();
                        }
                        using (var cmd = new SqlCommand(@"
                            UPDATE PageStatus
                            SET SignatureCount = CASE WHEN SignatureCount > 0 THEN SignatureCount-1 ELSE 0 END,
                                IsDisabled = 0
                            WHERE DocumentID=@DocID AND PageNumber=@PageNum AND IsConfirmed=0",
                            conn, tran))
                        {
                            cmd.Parameters.AddWithValue("@DocID", documentId);
                            cmd.Parameters.AddWithValue("@PageNum", pageNumber);
                            cmd.ExecuteNonQuery();
                        }
                        tran.Commit();
                    }
                    catch { tran.Rollback(); throw; }
                }
            }
        }
    }

    // ── Models ───────────────────────────────────────────────────
    public class SignatureResult
    {
        public int SignatureID { get; set; }
        public int SignatureCount { get; set; }
        public bool IsDisabled { get; set; }
    }

    public class SignatureRecord
    {
        public int SignatureID { get; set; }
        public string PDFName { get; set; }
        public int PageNumber { get; set; }
        public string VendorName { get; set; }
        public decimal XPosition { get; set; }   // actual pixels
        public decimal YPosition { get; set; }   // actual pixels
        public DateTime SignedOn { get; set; }
        public bool IsConfirmed { get; set; }
        public int SignatureCount { get; set; }
        public bool IsDisabled { get; set; }
        public string SignatureMode { get; set; }
        public int CanvasWidth { get; set; }
        public int CanvasHeight { get; set; }
        public bool IsCopy { get; set; }
    }

    public class PageStatusRecord
    {
        public int SignatureCount { get; set; }
        public bool IsDisabled { get; set; }
        public bool IsConfirmed { get; set; }
    }
}
