import unreal

print("Export-ish attrs:", [a for a in dir(unreal) if 'xport' in a.lower()])
print("GLB/OBJ enum attrs:", [a for a in dir(unreal) if 'GLB' in a or 'OBJ' in a or 'ExportFormat' in a])
# try common enum names
for cand in ("ExportFormat", "Exporter", "AssetExportTask"):
    print(cand, "exists:", hasattr(unreal, cand))
