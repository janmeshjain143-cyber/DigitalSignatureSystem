<%@ WebHandler Language="C#" Class="DigitalSignatureSystem.SignatureHandler" %>

// File: SignatureHandler.ashx — C# 5 compatible

using System;
using System.Web;
using System.Web.Script.Serialization;
using System.Collections.Generic;
using DigitalSignatureSystem.BLL;

namespace DigitalSignatureSystem
{
    public class SignatureHandler : IHttpHandler
    {
        private readonly SignatureManager    _mgr = new SignatureManager();
        private readonly JavaScriptSerializer _js = new JavaScriptSerializer();

        public void ProcessRequest(HttpContext ctx)
        {
            ctx.Response.ContentType = "application/json";
            ctx.Response.AddHeader("Cache-Control", "no-cache");

            try
            {
                string action = (ctx.Request["action"] ?? "").ToLower();
                switch (action)
                {
                    case "place":  HandlePlace(ctx);  break;
                    case "delete": HandleDelete(ctx); break;
                    case "list":   HandleList(ctx);   break;
                    default: Json(ctx, new { success = false, message = "Unknown action" }); break;
                }
            }
            catch (Exception ex)
            {
                Json(ctx, new { success = false, message = ex.Message });
            }
        }

        // ── Place Signature ──────────────────────────────────────
        private void HandlePlace(HttpContext ctx)
        {
            int    docId   = ToInt(ctx.Request["docId"]);
            string pdfName = ctx.Request["pdfName"] ?? "";
            int    page    = ToInt(ctx.Request["page"]);
            string vendor  = ctx.Request["vendor"]  ?? "";
            int    xPx     = ToInt(ctx.Request["x"]);         // pixel X
            int    yPx     = ToInt(ctx.Request["y"]);         // pixel Y
            int    canvasW = ToInt(ctx.Request["canvasW"]);   // canvas width
            int    canvasH = ToInt(ctx.Request["canvasH"]);   // canvas height
            bool   isCopy  = ctx.Request["isCopy"] == "1";   // copied or original

            if (docId <= 0 || page <= 0 || string.IsNullOrEmpty(vendor))
            {
                Json(ctx, new { success = false, message = "Invalid parameters." });
                return;
            }

            var r = _mgr.PlaceSignature(docId, pdfName, page, vendor, xPx, yPx, canvasW, canvasH, isCopy);

            Json(ctx, new
            {
                success        = r.Success,
                message        = r.Message,
                signatureId    = r.SignatureID,
                signatureCount = r.SignatureCount,
                isDisabled     = r.IsDisabled,
                signedOn       = DateTime.Now.ToString("dd-MMM-yyyy HH:mm:ss")
            });
        }

        // ── Delete Signature ─────────────────────────────────────
        private void HandleDelete(HttpContext ctx)
        {
            int sigId = ToInt(ctx.Request["sigId"]);
            int docId = ToInt(ctx.Request["docId"]);
            int page  = ToInt(ctx.Request["page"]);

            if (sigId <= 0 || docId <= 0)
            {
                Json(ctx, new { success = false, message = "Invalid parameters." });
                return;
            }

            _mgr.DeleteSignature(sigId, docId, page);
            Json(ctx, new { success = true, message = "Deleted." });
        }

        // ── List Signatures ──────────────────────────────────────
        private void HandleList(HttpContext ctx)
        {
            int docId = ToInt(ctx.Request["docId"]);
            if (docId <= 0)
            {
                Json(ctx, new { success = false, signatures = new object[0] });
                return;
            }

            var list   = _mgr.GetSignatures(docId);
            var result = new List<object>();

            foreach (var s in list)
            {
                result.Add(new
                {
                    id          = s.SignatureID,
                    page        = s.PageNumber,
                    vendor      = s.VendorName,
                    x           = (int)s.XPosition,     // pixels
                    y           = (int)s.YPosition,     // pixels
                    canvasW     = s.CanvasWidth,
                    canvasH     = s.CanvasHeight,
                    isCopy      = s.IsCopy,
                    signedOn    = s.SignedOn.ToString("dd-MMM-yyyy HH:mm:ss"),
                    isConfirmed = s.IsConfirmed,
                    isDisabled  = s.IsDisabled
                });
            }

            Json(ctx, new { success = true, signatures = result });
        }

        // ── Helpers ──────────────────────────────────────────────
        private void Json(HttpContext ctx, object obj)
        {
            ctx.Response.Write(_js.Serialize(obj));
        }

        private int ToInt(string s)
        {
            int v;
            int.TryParse(s, out v);
            return v;
        }

        public bool IsReusable
        {
            get { return false; }
        }
    }
}
