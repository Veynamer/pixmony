import { Artwork, Identified } from './Models';
export class ArtworkSource<T extends Identified = Artwork> implements IDataSource {
  private listeners: DataChangeListener[] = [];
  private rows: T[] = [];
  totalCount(): number { return this.rows.length; }
  getData(index: number): T { return this.rows[index]; }
  replace(rows: T[]): void {
    this.rows = rows;
    this.listeners.forEach((listener: DataChangeListener) => listener.onDataReloaded());
  }
  registerDataChangeListener(listener: DataChangeListener): void { this.listeners.push(listener); }
  unregisterDataChangeListener(listener: DataChangeListener): void {
    this.listeners = this.listeners.filter((value: DataChangeListener) => value !== listener);
  }
}
