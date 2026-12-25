// Who hears about what. No network calls here, so it can be tested on its own.
//
// order:   the row in `orders` (old is the row before an update, or null)
// context: { ownerId, restaurantName, customerName, itemName }

export function orderAlerts(type, order, old, context) {
  const { ownerId, restaurantName, customerName, itemName } = context;
  const before = old?.status ?? null;
  const now = order.status;
  if (before === now) return [];

  const alerts = [];
  const to = (userId, title, body) => alerts.push({ userId, title, body, data: { tab: "orders" } });

  // A free claim arrives already confirmed; a paid one is confirmed after payment
  if (now === "confirmed" && (type === "INSERT" || before === "pending")) {
    to(ownerId, "New order", `${customerName} reserved ${order.quantity} × ${itemName}.`);
    if (type === "UPDATE") {
      to(order.customer_id, "Order confirmed", `${itemName} at ${restaurantName}.`);
    }
  }

  if (now === "ready") {
    to(order.customer_id, "Your food is ready", "Show your pickup code at the counter.");
  }

  // An unpaid order that is dropped was never announced, so it stays quiet
  if (now === "cancelled" && (before === "confirmed" || before === "ready")) {
    if (order.cancelled_by !== ownerId) {
      to(ownerId, "Order cancelled", `${customerName} cancelled their order for ${itemName}.`);
    }
    if (order.cancelled_by !== order.customer_id) {
      to(order.customer_id, "Order cancelled", `Your order at ${restaurantName} was cancelled.`);
    }
  }

  return alerts;
}

// message: the row in `messages`
// context: { customerId, ownerId, restaurantName, customerName }
export function messageAlerts(message, context) {
  const fromRestaurant = message.sender_id === context.ownerId;
  return [{
    userId: fromRestaurant ? context.customerId : context.ownerId,
    title: fromRestaurant ? context.restaurantName : context.customerName,
    body: String(message.content ?? "").slice(0, 150),
    data: { tab: "messages", conversation_id: message.conversation_id },
  }];
}
