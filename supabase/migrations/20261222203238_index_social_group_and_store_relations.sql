create index if not exists conversation_groups_created_by_idx on public.conversation_groups(created_by);
create index if not exists conversation_group_members_added_by_idx on public.conversation_group_members(added_by);
create index if not exists group_messages_sender_idx on public.group_messages(sender_id);
create index if not exists live_gift_transactions_gift_idx on public.live_gift_transactions(gift_id);
create index if not exists live_gift_transactions_sender_idx on public.live_gift_transactions(sender_id);
create index if not exists store_payout_requests_store_idx on public.store_payout_requests(store_id);
create index if not exists store_wallet_transactions_order_idx on public.store_wallet_transactions(order_id);
create index if not exists store_wallet_transactions_store_idx on public.store_wallet_transactions(store_id);