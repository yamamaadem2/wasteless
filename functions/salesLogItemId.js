/**
 * Stable key for sales_logs / ml_predictions: catalog menu item when linked,
 * otherwise the surplus listing document id (legacy or unlinked listings).
 */
function resolveSalesLogItemId(surplusData, surplusDocId) {
  const catalog = surplusData && surplusData.catalogItemId;
  if (catalog != null && String(catalog).trim() !== '') {
    return String(catalog).trim();
  }
  return String(surplusDocId);
}

module.exports = { resolveSalesLogItemId };
