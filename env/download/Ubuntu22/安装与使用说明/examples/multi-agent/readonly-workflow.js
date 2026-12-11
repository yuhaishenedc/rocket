// Official Tool Catalog script BODY, supplied to the model-facing workflow tool.
// Documentation-checked, NOT live-model tested. No export, no invented CLI API.
phase("Read-only analysis");
const reports = await parallel([
  () => agent("Analyzer: read the C++ project. Report architecture, performance bottlenecks and evidence with file/line references. Do not modify files or run modifying commands.", { label: "Analyzer" }),
  () => agent("Reviewer: read the C++ project. Review integer boundaries, memory safety and thread safety. Report findings with file/line references. Do not modify files or run modifying commands.", { label: "Reviewer" }),
]);
if (reports.some((result) => result === null)) throw new Error("A child failed; human review required");
return { analyzer: reports[0], reviewer: reports[1], writesApproved: false };
