import { Component, OnInit, inject } from '@angular/core';
import { CommonModule } from '@angular/common';
import { HttpClient, provideHttpClient } from '@angular/common/http';
import { bootstrapApplication } from '@angular/platform-browser';

interface RuntimeConfig { environment: string; bannerText: string; }
interface EventItem { id: number; title: string; venue: string; price: number; availableSeats: number; }

@Component({
  selector: 'app-root',
  standalone: true,
  imports: [CommonModule],
  template: `
    <div style="max-width: 820px; margin: auto;">
      <header style="display:flex; justify-content:space-between; align-items:center; border-bottom:1px solid #334155; padding-bottom:1rem;">
        <h1 style="margin:0;">TicketFlow</h1>
        <span style="padding:0.3rem 0.8rem; border-radius:999px; background:#2563eb; font-weight:600;">
          {{ config.environment }}
        </span>
      </header>
      <p style="color:#94a3b8;">{{ config.bannerText }}</p>

      <h2>Events (from CatalogApi)</h2>
      <ul>
        <li *ngFor="let ev of events" style="margin-bottom:0.5rem;">
          <strong>{{ ev.title }}</strong> — {{ ev.venue }} (\${{ ev.price }})
          <button (click)="book(ev.id)" style="margin-left:0.5rem;">Book 1 Ticket</button>
        </li>
      </ul>

      <p *ngIf="orderMessage" style="color:#4ade80;">{{ orderMessage }}</p>
      <p *ngIf="errorMessage" style="color:#f87171;">{{ errorMessage }}</p>
    </div>
  `
})
export class AppComponent implements OnInit {
  private http = inject(HttpClient);
  config: RuntimeConfig = { environment: 'LOADING', bannerText: '' };
  events: EventItem[] = [];
  orderMessage = '';
  errorMessage = '';

  ngOnInit(): void {
    this.http.get<RuntimeConfig>('/assets/config.json').subscribe({
      next: cfg => (this.config = cfg),
      error: () => (this.config = { environment: 'DEFAULT', bannerText: 'Runtime config fallback' })
    });
    this.http.get<EventItem[]>('/api/catalog/events').subscribe({
      next: data => (this.events = data),
      error: err => (this.errorMessage = `CatalogApi error: ${err.status}`)
    });
  }

  book(eventId: number): void {
    this.orderMessage = '';
    this.errorMessage = '';
    this.http.post<any>('/api/orders', { eventId, customerName: 'LabUser', quantity: 1 }).subscribe({
      next: res => (this.orderMessage = `Order created: ${res.id} ($${res.totalAmount})`),
      error: err => (this.errorMessage = `OrderingApi error: ${err.status}`)
    });
  }
}

bootstrapApplication(AppComponent, { providers: [provideHttpClient()] });
